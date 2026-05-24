defmodule MyoningApi.RateLimiterTest do
  # The limiter is a singleton started in the app supervision tree. We key each
  # test on a unique bucket so concurrent async tests never share a counter.
  use ExUnit.Case, async: true

  alias MyoningApi.RateLimiter

  defp bucket(name), do: {name, System.unique_integer([:positive])}

  describe "hit/3" do
    test "allows requests up to the limit, then denies" do
      b = bucket("allow-then-deny")

      assert {:allow, 1} = RateLimiter.hit(b, 3, 60)
      assert {:allow, 2} = RateLimiter.hit(b, 3, 60)
      assert {:allow, 3} = RateLimiter.hit(b, 3, 60)
      assert {:deny, retry_after} = RateLimiter.hit(b, 3, 60)
      assert retry_after > 0 and retry_after <= 60
    end

    test "a limit of zero denies the first request" do
      b = bucket("zero-limit")
      assert {:deny, _retry_after} = RateLimiter.hit(b, 0, 60)
    end

    test "separate buckets are counted independently" do
      a = bucket("indep-a")
      c = bucket("indep-c")

      assert {:allow, 1} = RateLimiter.hit(a, 1, 60)
      # Different bucket: its own fresh counter, not affected by `a`.
      assert {:allow, 1} = RateLimiter.hit(c, 1, 60)
      assert {:deny, _} = RateLimiter.hit(a, 1, 60)
    end

    test "retry_after reflects time left in the current window" do
      b = bucket("retry-after")
      # Window of 60s; first hit allowed, second denied with retry_after <= 60.
      assert {:allow, 1} = RateLimiter.hit(b, 1, 60)
      assert {:deny, retry_after} = RateLimiter.hit(b, 1, 60)
      assert retry_after >= 1 and retry_after <= 60
    end

    test "peek/2 reports the live count without incrementing" do
      b = bucket("peek")
      assert RateLimiter.peek(b, 60) == 0
      assert {:allow, 1} = RateLimiter.hit(b, 5, 60)
      assert RateLimiter.peek(b, 60) == 1
      # peek again — still 1, peek doesn't count.
      assert RateLimiter.peek(b, 60) == 1
    end
  end
end
