// myoning storefront — LiveView client entrypoint.
import "phoenix_html";
import { Socket } from "phoenix";
import { LiveSocket } from "phoenix_live_view";

const csrfToken = document
  .querySelector("meta[name='csrf-token']")
  .getAttribute("content");

// Records the order on the server when the buyer taps "Pedir por WhatsApp",
// without preventing the link's default action — so WhatsApp still opens from
// the user's gesture (a server-driven window.open would be popup-blocked).
const Hooks = {
  OrderOnTap: {
    mounted() {
      this.el.addEventListener("click", () => {
        if (this.el.dataset.ordering) return; // ignore accidental double-taps
        this.el.dataset.ordering = "1";
        this.pushEvent("order", {});
      });
    }
  }
};

const liveSocket = new LiveSocket("/live", Socket, {
  params: { _csrf_token: csrfToken },
  hooks: Hooks
});

liveSocket.connect();
window.liveSocket = liveSocket;
