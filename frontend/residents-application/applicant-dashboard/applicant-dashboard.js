// applicant-dashboard.js
// Renders the freshly created application's dashboard. After POST /resident-application
// succeeds the backend redirects with a session, and this page GETs
// /dashboard/applicant to display the details.


// Fills the authorized-applicant dashboard with the signed-in applicant's
// details.
//
// Flow:
//   1. The user signs in on application-status.html. The backend verifies
//      the credentials, sets httponly session cookies and the frontend
//      redirects here.
//   2. This page GETs /dashboard/applicant on the FastAPI backend at
//      127.0.0.1:8002 (cross-origin; credentials are included so the cookies
//      travel with the request). The backend returns the applicant's JSON
//      details.
//   3. A 401 / missing session sends the user back to the sign-in page.

document.addEventListener("DOMContentLoaded", async () => {
  // Derive the backend URL from the page host so it works over SSH tunnels too.
  // (Hardcoding 127.0.0.1 resolved to the client's own machine when tunneled.)
  const API_BASE = ["127.0.0.1", "localhost"].includes(window.location.hostname)
    ? `${window.location.protocol}//${window.location.hostname}:8002`
    : window.location.origin;
  const LOGIN_PAGE = "../application.html";

  const dash = document.getElementById("dash");
  const errorCard = document.getElementById("error-card");
  const errorDetail = document.getElementById("error-detail");

  const avatar = document.getElementById("avatar");
  const heroName = document.getElementById("hero-name");

  const statusStamp = document.getElementById("status-stamp");
  const statusValue = document.getElementById("status-value");

  const metaGmail = document.getElementById("meta-gmail");
  const metaDob = document.getElementById("meta-dob");
  const metaContact = document.getElementById("meta-contact");
  const metaAadhar = document.getElementById("meta-aadhar");

  const detailName = document.getElementById("detail-name");
  const detailRoom = document.getElementById("detail-room");
  const detailStatus = document.getElementById("detail-status");
  const detailAddress = document.getElementById("detail-address");

  const stepReview = document.getElementById("step-review");
  const stepDecision = document.getElementById("step-decision");
  const signoutBtn = document.getElementById("signout-btn");

  /* ---------------- Load the applicant's details ---------------- */
  try {
    const res = await fetch(`${API_BASE}/dashboard/applicant`, {
      credentials: "include", // send the backend session cookies
    });

    if (res.status === 401) {
      // Session missing or expired -> send the user back to sign in.
      showLogin();
      return;
    }

    const details = await parseBody(res);

    if (res.ok && details && details.Name) {
      render(details);
    } else {
      // Anything else (e.g. a 500 from the backend) is a server failure,
      // not a session problem — show the error card instead of silently
      // bouncing the user to the login page.
      showError("The server could not load your application right now. Please sign in again in a moment.");
    }
  } catch (err) {
    console.error("Could not load applicant details:", err);
    showError("The backend could not be reached.  Make sure the server is running, then try signing in again.");
  }

  /* Parse the response body defensively — a crashed uvicorn backend may
     answer with plain text or empty payloads. */
  async function parseBody(res) {
    const text = await res.text();
    try {
      return JSON.parse(text);
    } catch {
      return {};
    }
  }

  function showLogin() {
    window.location.replace(LOGIN_PAGE);
  }

  function showError(text) {
    dash.hidden = true;
    errorDetail.textContent = text;
    errorCard.hidden = false;
  }

  /* ---------------- Rendering ---------------- */
  function render(details) {
    // Hero: initials avatar + name.
    const initials = details.Name
      .trim()
      .split(/\s+/)
      .slice(0, 2)
      .map((part) => part[0])
      .join("");
    avatar.textContent = initials;
    heroName.textContent = `${details.Name}'s Application`;

    // Status stamp.
    const status = details.Status || "PENDING";
    const isApproved = String(status).toUpperCase() === "APPROVED";
    statusValue.textContent = status;
    statusStamp.classList.toggle("is-approved", isApproved);

    // Meta rail.
    metaGmail.textContent = details.Gmail || "—";
    metaDob.textContent = formatDate(details);
    metaContact.textContent = details["Contact Number"] || "—";
    metaAadhar.textContent = details["Aadhar Number"] || "—";

    // Application panel.
    detailName.textContent = details.Name;
    detailRoom.textContent = details["Room seater"] || "—";
    detailStatus.textContent = status;
    detailAddress.textContent = details.Address || "—";

    // Timeline: "Identity verified" is always done; the review and decision
    // steps close in once the office reaches those stages.
    dash.hidden = false;
    markTimeline(details, isApproved, stepReview);

    window.scrollTo({ top: 0, behavior: "smooth" });
  }

  function markTimeline(details, isApproved) {
    if (isApproved) {
      stepReview.classList.add("is-done");
      stepDecision.classList.add("is-done");
    }
  }

  function formatDate(details) {
    const d = details["Day of birth"];
    const m = details["Month of birth"];
    const y = details["Year of birth"];
    if (d === undefined || d === null) return "—";
    const pad = (n) => String(n).padStart(2, "0");
    return `${pad(d)}/${pad(m)}/${y}`;
  }

  /* ---------------- Sign out ---------------- */
  signoutBtn.addEventListener("click", () => {
    // The backend session cookie is httponly so it cannot be cleared from
    // here; the session also lapses automatically. Return to sign in.
    window.location.replace(LOGIN_PAGE);
  });
});
