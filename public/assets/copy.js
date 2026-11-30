/* Copy helper for doc pages that load this file explicitly.
   Main copy UX also lives in app.js; this keeps en/system self-contained. */
(function () {
  "use strict";
  document.addEventListener("DOMContentLoaded", () => {
    document.querySelectorAll("pre").forEach((block) => {
      if (block.querySelector(".copy-btn")) return;
      const btn = document.createElement("button");
      btn.type = "button";
      btn.textContent = "Copy";
      btn.className = "copy-btn";
      block.prepend(btn);
      btn.addEventListener("click", async () => {
        try {
          await navigator.clipboard.writeText(block.innerText.replace(/^Copy\n?/, ""));
          btn.textContent = "Copied";
          setTimeout(() => (btn.textContent = "Copy"), 1500);
        } catch (_) {
          btn.textContent = "Fail";
          setTimeout(() => (btn.textContent = "Copy"), 1500);
        }
      });
    });
  });
})();
