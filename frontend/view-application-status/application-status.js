// application-status.js
// Bridges application-status.html with the FastAPI backend at 127.0.0.1:8002
// (cross-origin requests; the backend's CORS middleware allows :8001).
//
// Flow:
//   1. POST /application-status with the applicant's Gmail + password.
//      On success the backend responds with a 303 redirect to its applicant
//      dashboard, sets session cookies; the login page then redirects the
//      browser to authorized-applicant/, which renders the full details view.
//   2. Wrong credentials come back as `{"message": "Email ID or password is
//      wrong!"}` — shown as an inline error.

document.addEventListener("DOMContentLoaded", () => {
  const loginCard = document.getElementById("login-card");
  const form = document.getElementById("status-form");
  const submitBtn = document.getElementById("submit-btn");
  const btnLabel = submitBtn.querySelector(".btn-label");
  const spinner = document.getElementById("spinner");
  const msg = document.getElementById("form-msg");

  // Derive the backend URL from the page host so it works over SSH tunnels too.
  // (Hardcoding 127.0.0.1 resolved to the client's own machine when tunneled.)
  const API_BASE = ["127.0.0.1", "localhost"].includes(window.location.hostname)
    ? `${window.location.protocol}//${window.location.hostname}:8002`
    : window.location.origin;
  const DASHBOARD_PAGE = "authorized-applicant/authorized-applicant.html";

  /* ---------------- Simple client side validation ---------------- */
  function validate(data) {
    const errors = [];

    if (!data.gmail.trim()) {
      errors.push("Gmail address is required.");
    } else if (
      !/^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(data.gmail)
    ) {
      errors.push("A valid Gmail/email address is required.");
    }
    if (data.password.length < 8)
      errors.push("Password must be at least 8 characters.");

    return errors;
  }

  function markInvalid(el, invalid) {
    el.classList.toggle("invalid", invalid);
  }

  /* ---------------- Sign in ---------------- */
  form.addEventListener("submit", async (event) => {
    event.preventDefault();

    const data = {
      gmail: form.gmail.value.trim(),
      password: form.password.value,
    };

    const gmailValid =
      /^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$/.test(data.gmail);
    markInvalid(form.gmail, data.gmail !== "" && !gmailValid);
    markInvalid(form.password, data.password.length < 8);

    const errors = validate(data);
    showMsg(errors.join(" "), "error");
    if (errors.length > 0) return;

    setLoading(true);
    try {
      const res = await fetch(`${API_BASE}/application-status`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify(data),
        credentials: "include", // store the session cookies the backend sets
      });

      const body = await res.json();

      if (res.ok && body.Name) {
        // Credentials verified and session cookies are in place — the full
        // details are rendered on the dedicated authorized applicant page.
        window.location.assign(DASHBOARD_PAGE);
        return;
      } else {
        // Invalid credentials arrive as {"message": "..."}; an expired or
        // missing session arrives as {"detail": "..."}.
        const reason =
          body.message || body.detail || "Sign in failed. Please try again.";
        showMsg(
          typeof reason === "string"
            ? reason
            : "Sign in failed. Please try again.",
          "error"
        );
      }
    } catch (err) {
      console.error("Sign in failed:", err);
      showMsg(
        "Something went wrong. Please check that the backend is running and try again.",
        "error"
      );
    } finally {
      setLoading(false);
    }
  });

  /* ---------------- Utilities ---------------- */
  function showMsg(text, type) {
    if (!text) { msg.hidden = true; return; }
    msg.textContent = text;
    msg.className = `msg ${type}`;
    msg.hidden = false;
  }

  function setLoading(loading) {
    submitBtn.disabled = loading;
    spinner.hidden = !loading;
    btnLabel.textContent = loading ? "Signing in…" : "Sign In";
  }
});
