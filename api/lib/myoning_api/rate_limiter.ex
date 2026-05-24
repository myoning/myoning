defmodule MyoningApi.RateLimiter do
  @moduledoc """
  Fixed-window, in-memory rate limiter backed by a single ETS table.

  A GenServer owns the table (so the table dies with the process and is
  recreated on restart) and periodically sweeps expired windows, but the hot
  path never touches the GenServer: `hit/3` increments an ETS counter with an
  atomic `:ets.update_counter/4`, so concurrent requests don't serialize
  through a single process.

  Counters are keyed by `{bucket, window_start}` where `window_start` is the
  unix-second the current window began (`now - rem(now, window)`). Each entry
  is `{key, count, expires_at}`. A window simply expires once wall-clock passes
  its end; the sweeper reclaims the rows so the table can't grow unbounded.

  This is a single-node limiter. The API runs as one node behind nginx, so a
  shared store (Redis/Mnesia) would be over-engineering here; if the app is
  ever scaled horizontally this is the seam to revisit.
  """

  use GenServer

  @table __MODULE__
  # How often the sweeper drops expired window rows.
  @sweep_interval_ms :timer.minutes(1)

  # ---- public API ------------------------------------------------------

  def start_link(opts) do
    GenServer.start_link(__MODULE__, opts, name: __MODULE__)
  end

  @doc """
  Count one request against `bucket` for the current `window_seconds` window.

  Returns `{:allow, count}` when the request is within `limit` (count is the
  running total including this hit), or `{:deny, retry_after_seconds}` when it
  would exceed `limit` — `retry_after_seconds` is how long until the window
  rolls over. The denied hit is still counted, which is the conservative
  choice for paid sends: a client hammering the endpoint stays denied for the
  full window rather than slipping through on counter resets.
  """
  def hit(bucket, limit, window_seconds)
      when is_integer(limit) and is_integer(window_seconds) and window_seconds > 0 do
    now = System.system_time(:second)
    window_start = now - rem(now, window_seconds)
    window_end = window_start + window_seconds
    key = {bucket, window_start}

    # Atomically bump the counter, seeding {count=0, expires_at} on first hit.
    # A list of ops returns a list of results; the expires_at slot (pos 3) is
    # read back with a +0 "increment" so it's set once on insert, never moved.
    [count, _expires_at] =
      :ets.update_counter(@table, key, [{2, 1}, {3, 0}], {key, 0, window_end})

    if count <= limit do
      {:allow, count}
    else
      {:deny, max(window_end - now, 1)}
    end
  end

  @doc false
  # Test/inspection helper: current count for a bucket in its live window.
  def peek(bucket, window_seconds) do
    now = System.system_time(:second)
    window_start = now - rem(now, window_seconds)

    case :ets.lookup(@table, {bucket, window_start}) do
      [{_key, count, _expires}] -> count
      [] -> 0
    end
  end

  @doc false
  # Test helper: wipe all counters.
  def reset_all do
    :ets.delete_all_objects(@table)
    :ok
  end

  # ---- GenServer -------------------------------------------------------

  @impl true
  def init(_opts) do
    :ets.new(@table, [
      :named_table,
      :set,
      :public,
      read_concurrency: true,
      write_concurrency: true
    ])

    schedule_sweep()
    {:ok, %{}}
  end

  @impl true
  def handle_info(:sweep, state) do
    now = System.system_time(:second)
    # Drop every row whose window has ended. Match spec: expires_at (pos 3) =< now.
    :ets.select_delete(@table, [{{:_, :_, :"$1"}, [{:"=<", :"$1", now}], [true]}])
    schedule_sweep()
    {:noreply, state}
  end

  defp schedule_sweep do
    Process.send_after(self(), :sweep, @sweep_interval_ms)
  end
end
