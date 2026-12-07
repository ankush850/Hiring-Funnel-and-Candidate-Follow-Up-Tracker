const charts = {};

function showToast(message) {
  const el = document.getElementById("toast");
  el.textContent = message;
  el.classList.remove("hidden");
  clearTimeout(showToast._timer);
  showToast._timer = setTimeout(() => el.classList.add("hidden"), 3200);
}

async function fetchJson(url, options = {}) {
  const res = await fetch(url, {
    headers: { "Content-Type": "application/json" },
    ...options,
  });
  if (!res.ok) {
    const err = await res.json().catch(() => ({ detail: res.statusText }));
    throw new Error(err.detail || "Request failed");
  }
  return res.json();
}

function renderChart(canvasId, config) {
  if (typeof Chart === "undefined") return;
  if (charts[canvasId]) charts[canvasId].destroy();
  const ctx = document.getElementById(canvasId).getContext("2d");
  charts[canvasId] = new Chart(ctx, config);
}

function fillSelect(selectId, items, includeAllLabel = null) {
  const sel = document.getElementById(selectId);
  if (!sel) return;
  const current = sel.value;
  sel.innerHTML = includeAllLabel ? `<option value="">${includeAllLabel}</option>` : "";
  items.forEach((val) => {
    const opt = document.createElement("option");
    opt.value = val;
    opt.textContent = val;
    sel.appendChild(opt);
  });
  if (current && items.includes(current)) sel.value = current;
}

async function loadFilterOptions() {
  const opts = await fetchJson("/api/candidates/filters");
  fillSelect("cand-status", opts.statuses, "All Statuses");
  fillSelect("cand-source", opts.sources, "All Sources");
  fillSelect("cand-position", opts.positions, "All Positions");
  fillSelect("cand-recruiter", opts.recruiters, "All Recruiters");
  fillSelect("fu-filter-recruiter", opts.recruiters, "All Recruiters");

  fillSelect("add-cand-pos", opts.positions);
  fillSelect("add-cand-src", opts.sources);
  fillSelect("add-cand-rec", opts.recruiters);
  fillSelect("add-cand-nat", opts.nationalities);
  fillSelect("add-fu-rec", opts.recruiters);

  fillSelect("ml-position", opts.positions);
  fillSelect("ml-source", opts.sources);
  fillSelect("ml-recruiter", opts.recruiters);
  fillSelect("ml-nationality", opts.nationalities);
}

async function loadOverview() {
  const [ov, funnel, sources, positions] = await Promise.all([
    fetchJson("/api/analytics/overview"),
    fetchJson("/api/analytics/funnel"),
    fetchJson("/api/analytics/sources"),
    fetchJson("/api/analytics/positions"),
  ]);

  document.getElementById("nav-followup-badge").textContent = ov.pending_followups;

  const kpis = [
    { label: "Total Applications", value: ov.total_applications, sub: `${ov.earliest_application} to ${ov.latest_application}` },
    { label: "Shortlisted", value: ov.shortlisted, sub: `${ov.shortlist_rate_percentage}% of applications` },
    { label: "Interview Activity", value: ov.interview_activity, sub: `${funnel.conversions.shortlist_to_interview}% of shortlisted` },
    { label: "Hired", value: ov.hired, sub: `${ov.hire_rate_percentage}% overall hire rate` },
    { label: "Avg Expected Salary", value: `SAR ${Number(ov.avg_expected_salary).toLocaleString()}`, sub: `${ov.total_positions} positions` },
    { label: "Stalled / Follow-Ups", value: `${ov.stalled_candidates} / ${ov.pending_followups}`, sub: "Stalled shortlisted / Pending tasks" },
  ];

  document.getElementById("kpi-grid").innerHTML = kpis
    .map(
      (k) => `
      <div class="kpi-card">
        <div class="kpi-label">${k.label}</div>
        <div class="kpi-value">${k.value}</div>
        <div class="kpi-sub">${k.sub}</div>
      </div>`
    )
    .join("");

  renderChart("chart-funnel", {
    type: "bar",
    data: {
      labels: funnel.stages.map((s) => s.stage),
      datasets: [
        {
          label: "Candidates",
          data: funnel.stages.map((s) => s.count),
          backgroundColor: ["#6366f1", "#38bdf8", "#f59e0b", "#10b981"],
          borderRadius: 8,
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
        y: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
      },
    },
  });

  const convItems = [
    {
      title: "Application → Shortlisted",
      meta: `${funnel.drop_offs.application_to_shortlist} candidates did not advance`,
      rate: `${funnel.conversions.application_to_shortlist}%`,
    },
    {
      title: "Shortlisted → Interview Activity",
      meta: `${funnel.drop_offs.shortlist_to_interview} shortlisted candidates awaiting interview`,
      rate: `${funnel.conversions.shortlist_to_interview}%`,
    },
    {
      title: "Interview Activity → Hired",
      meta: `${funnel.drop_offs.interview_to_hire} largest absolute funnel drop-off`,
      rate: `${funnel.conversions.interview_to_hire}%`,
    },
    {
      title: "Overall Application → Hired",
      meta: "End-to-end pipeline conversion",
      rate: `${funnel.conversions.application_to_hire}%`,
    },
  ];
  document.getElementById("conversion-breakdown").innerHTML = convItems
    .map(
      (c) => `
      <div class="conv-item">
        <div>
          <strong>${c.title}</strong>
          <div class="muted">${c.meta}</div>
        </div>
        <span class="conv-metric">${c.rate}</span>
      </div>`
    )
    .join("");

  renderChart("chart-sources", {
    type: "bar",
    data: {
      labels: sources.map((s) => s.name),
      datasets: [
        { label: "Applications", data: sources.map((s) => s.applications), backgroundColor: "#6366f1", borderRadius: 6 },
        { label: "Hired", data: sources.map((s) => s.hired), backgroundColor: "#10b981", borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: "#cbd5e1" } } },
      scales: {
        x: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
        y: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
      },
    },
  });

  const topPos = positions.slice(0, 8);
  renderChart("chart-positions", {
    type: "bar",
    data: {
      labels: topPos.map((p) => p.name),
      datasets: [
        { label: "Applications", data: topPos.map((p) => p.applications), backgroundColor: "#38bdf8", borderRadius: 6 },
        { label: "Hired", data: topPos.map((p) => p.hired), backgroundColor: "#10b981", borderRadius: 6 },
      ],
    },
    options: {
      indexAxis: "y",
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: "#cbd5e1" } } },
      scales: {
        x: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
        y: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
      },
    },
  });
}

async function loadCandidates() {
  const params = new URLSearchParams();
  const search = document.getElementById("cand-search").value.trim();
  const status = document.getElementById("cand-status").value;
  const source = document.getElementById("cand-source").value;
  const position = document.getElementById("cand-position").value;
  const recruiter = document.getElementById("cand-recruiter").value;
  if (search) params.set("search", search);
  if (status) params.set("status", status);
  if (source) params.set("source", source);
  if (position) params.set("position", position);
  if (recruiter) params.set("recruiter", recruiter);

  const data = await fetchJson(`/api/candidates?${params.toString()}&limit=100`);
  const tbody = document.getElementById("candidates-tbody");
  tbody.innerHTML = data.items
    .map(
      (c) => `
      <tr>
        <td><strong>${c.candidate_id}</strong></td>
        <td>${c.application_date}</td>
        <td>${c.position_applied_for}</td>
        <td>${c.application_source}</td>
        <td>${c.years_of_experience} yrs</td>
        <td>${Number(c.expected_salary_sar).toLocaleString()}</td>
        <td>
          <select class="inline-status" data-id="${c.candidate_id}">
            ${["Applied","Under Review","Shortlisted","Interview Scheduled","Interviewed","Offer Extended","Hired","Rejected","Withdrawn"]
              .map((st) => `<option value="${st}" ${st === c.status ? "selected" : ""}>${st}</option>`)
              .join("")}
          </select>
        </td>
        <td>${c.interview_status}</td>
        <td>${c.recruiter_assigned}</td>
        <td>
          <button class="btn btn-secondary btn-sm btn-schedule-fu" data-id="${c.candidate_id}" data-rec="${c.recruiter_assigned}">
            + Follow-Up
          </button>
        </td>
      </tr>`
    )
    .join("");

  tbody.querySelectorAll(".inline-status").forEach((sel) => {
    sel.addEventListener("change", async (e) => {
      const id = e.target.dataset.id;
      const newStatus = e.target.value;
      try {
        await fetchJson(`/api/candidates/${id}`, {
          method: "PATCH",
          body: JSON.stringify({ status: newStatus }),
        });
        showToast(`Updated ${id} status to ${newStatus}`);
        loadOverview();
      } catch (err) {
        showToast(err.message);
      }
    });
  });

  tbody.querySelectorAll(".btn-schedule-fu").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.getElementById("fu-cand-id").value = btn.dataset.id;
      document.getElementById("add-fu-rec").value = btn.dataset.rec;
      document.getElementById("modal-followup").classList.remove("hidden");
    });
  });
}

async function loadFollowUps() {
  const params = new URLSearchParams();
  const status = document.getElementById("fu-filter-status").value;
  const priority = document.getElementById("fu-filter-priority").value;
  const recruiter = document.getElementById("fu-filter-recruiter").value;
  if (status) params.set("status", status);
  if (priority) params.set("priority", priority);
  if (recruiter) params.set("recruiter", recruiter);

  const data = await fetchJson(`/api/followups?${params.toString()}`);
  const s = data.summary;
  document.getElementById("nav-followup-badge").textContent = s.pending || 0;

  document.getElementById("followup-kpis").innerHTML = [
    { label: "Total Follow-Ups", value: s.total || 0 },
    { label: "Pending Tasks", value: s.pending || 0 },
    { label: "High Priority Pending", value: s.high_priority_pending || 0 },
    { label: "Completed", value: s.completed || 0 },
  ]
    .map(
      (k) => `<div class="kpi-card"><div class="kpi-label">${k.label}</div><div class="kpi-value">${k.value}</div></div>`
    )
    .join("");

  const tbody = document.getElementById("followups-tbody");
  tbody.innerHTML = data.items
    .map((f) => {
      const pClass = f.priority === "High" ? "pill-bad" : f.priority === "Medium" ? "pill-warn" : "pill-ok";
      const sClass = f.status === "Completed" ? "pill-ok" : "pill-warn";
      return `
        <tr>
          <td><strong>${f.candidate_id}</strong></td>
          <td>${f.position_applied_for}</td>
          <td>${f.recruiter_assigned}</td>
          <td>${f.follow_up_type}</td>
          <td>${f.due_date}</td>
          <td><span class="pill ${pClass}">${f.priority}</span></td>
          <td><span class="pill ${sClass}">${f.status}</span></td>
          <td title="${f.notes}">${(f.notes || "").slice(0, 42)}</td>
          <td>
            ${
              f.status === "Pending"
                ? `<button class="btn btn-success btn-sm btn-complete-fu" data-id="${f.id}">Complete</button>`
                : `<span class="muted">Done</span>`
            }
          </td>
        </tr>`;
    })
    .join("");

  tbody.querySelectorAll(".btn-complete-fu").forEach((btn) => {
    btn.addEventListener("click", async () => {
      await fetchJson(`/api/followups/${btn.dataset.id}`, {
        method: "PATCH",
        body: JSON.stringify({ status: "Completed" }),
      });
      showToast("Follow-up marked as Completed");
      loadFollowUps();
      loadOverview();
    });
  });
}

async function loadMLSection() {
  const [metrics, scores] = await Promise.all([
    fetchJson("/api/ml/metrics"),
    fetchJson("/api/ml/candidate-scores?limit=15"),
  ]);

  const hm = metrics.hire_model;
  const sm = metrics.shortlist_model;
  document.getElementById("ml-metrics-badge").textContent = `Trained on ${metrics.records_used} records`;
  document.getElementById("ml-metrics-summary").innerHTML = `
    <span class="metric-chip">Hire Accuracy: <strong>${(hm.accuracy * 100).toFixed(1)}%</strong></span>
    <span class="metric-chip">Hire CV ROC-AUC: <strong>${hm.cv_roc_auc_mean}</strong></span>
    <span class="metric-chip">Shortlist F1: <strong>${sm.f1_score}</strong></span>
    <span class="metric-chip">Shortlist CV ROC-AUC: <strong>${sm.cv_roc_auc_mean}</strong></span>
  `;

  const topFeats = hm.top_features.slice(0, 8);
  renderChart("chart-features", {
    type: "bar",
    data: {
      labels: topFeats.map((f) => f.feature),
      datasets: [
        {
          label: "Importance",
          data: topFeats.map((f) => f.importance),
          backgroundColor: "#6366f1",
          borderRadius: 6,
        },
      ],
    },
    options: {
      indexAxis: "y",
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
        y: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
      },
    },
  });

  document.getElementById("ml-scores-tbody").innerHTML = scores
    .map(
      (c) => `
      <tr>
        <td><strong>${c.candidate_id}</strong></td>
        <td>${c.position_applied_for}</td>
        <td>${c.application_source}</td>
        <td>${c.years_of_experience} yrs</td>
        <td>${Number(c.expected_salary_sar).toLocaleString()}</td>
        <td>${c.status}</td>
        <td>${c.shortlist_percentage}%</td>
        <td><strong>${c.hire_percentage}%</strong></td>
        <td><span class="pill ${c.potential_tier.startsWith("High") ? "pill-ok" : c.potential_tier.startsWith("Medium") ? "pill-warn" : "pill-bad"}">${c.potential_tier}</span></td>
      </tr>`
    )
    .join("");
}

async function loadSegments() {
  const [recruiters, exp, salary, quality] = await Promise.all([
    fetchJson("/api/analytics/recruiters"),
    fetchJson("/api/analytics/experience"),
    fetchJson("/api/analytics/salary"),
    fetchJson("/api/analytics/quality"),
  ]);

  renderChart("chart-recruiters", {
    type: "bar",
    data: {
      labels: recruiters.map((r) => r.name),
      datasets: [
        { label: "Applications", data: recruiters.map((r) => r.applications), backgroundColor: "#38bdf8", borderRadius: 6 },
        { label: "Hired", data: recruiters.map((r) => r.hired), backgroundColor: "#10b981", borderRadius: 6 },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: "#cbd5e1" } } },
      scales: {
        x: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
        y: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
      },
    },
  });

  renderChart("chart-experience", {
    type: "line",
    data: {
      labels: exp.map((e) => e.band),
      datasets: [
        {
          label: "Hire Rate %",
          data: exp.map((e) => e.hire_rate),
          borderColor: "#10b981",
          backgroundColor: "rgba(16, 185, 129, 0.2)",
          fill: true,
          tension: 0.3,
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { labels: { color: "#cbd5e1" } } },
      scales: {
        x: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
        y: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
      },
    },
  });

  renderChart("chart-salary", {
    type: "bar",
    data: {
      labels: salary.map((s) => s.band),
      datasets: [
        {
          label: "Hire Rate %",
          data: salary.map((s) => s.hire_rate),
          backgroundColor: "#f59e0b",
          borderRadius: 6,
        },
      ],
    },
    options: {
      responsive: true,
      maintainAspectRatio: false,
      plugins: { legend: { display: false } },
      scales: {
        x: { ticks: { color: "#cbd5e1" }, grid: { display: false } },
        y: { ticks: { color: "#94a3b8" }, grid: { color: "#1e293b" } },
      },
    },
  });

  const qRows = [
    { label: "Total Records / Unique IDs", val: `${quality.total_records} / ${quality.unique_candidates}` },
    { label: "Numeric Anomalies (Age/Exp/Salary)", val: quality.numeric_anomalies },
    { label: "Not Shortlisted with Interview Activity", val: quality.not_shortlisted_with_interview },
    { label: "Hired Without Passed Interview", val: quality.hired_without_passed_interview },
  ];
  document.getElementById("quality-panel").innerHTML = qRows
    .map(
      (q) => `<div class="conv-item"><strong>${q.label}</strong><span class="conv-metric">${q.val}</span></div>`
    )
    .join("");
}

function setupEventListeners() {
  document.querySelectorAll(".tab-btn").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.querySelectorAll(".tab-btn").forEach((b) => b.classList.remove("active"));
      document.querySelectorAll(".tab-panel").forEach((p) => p.classList.remove("active"));
      btn.classList.add("active");
      document.getElementById(`tab-${btn.dataset.tab}`).classList.add("active");
    });
  });

  document.querySelectorAll("[data-close]").forEach((btn) => {
    btn.addEventListener("click", () => {
      document.getElementById(btn.dataset.close).classList.add("hidden");
    });
  });

  document.getElementById("btn-refresh-all").addEventListener("click", async () => {
    await refreshAll();
    showToast("Dashboard refreshed");
  });

  ["cand-search", "cand-status", "cand-source", "cand-position", "cand-recruiter"].forEach((id) => {
    document.getElementById(id).addEventListener("input", loadCandidates);
  });

  ["fu-filter-status", "fu-filter-priority", "fu-filter-recruiter"].forEach((id) => {
    document.getElementById(id).addEventListener("change", loadFollowUps);
  });

  document.getElementById("btn-open-add-cand").addEventListener("click", () => {
    document.getElementById("modal-candidate").classList.remove("hidden");
  });

  document.getElementById("btn-open-add-fu").addEventListener("click", () => {
    document.getElementById("modal-followup").classList.remove("hidden");
  });

  document.getElementById("btn-auto-flag").addEventListener("click", async () => {
    const res = await fetchJson("/api/followups/auto-flag", { method: "POST" });
    showToast(`Auto-flagged ${res.created_count} stalled candidates`);
    loadFollowUps();
    loadOverview();
  });

  document.getElementById("form-add-candidate").addEventListener("submit", async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    const payload = Object.fromEntries(fd.entries());
    payload.age = Number(payload.age);
    payload.years_of_experience = Number(payload.years_of_experience);
    payload.expected_salary_sar = Number(payload.expected_salary_sar);
    try {
      const created = await fetchJson("/api/candidates", {
        method: "POST",
        body: JSON.stringify(payload),
      });
      document.getElementById("modal-candidate").classList.add("hidden");
      e.target.reset();
      showToast(`Added candidate ${created.candidate_id}`);
      await refreshAll();
    } catch (err) {
      showToast(err.message);
    }
  });

  document.getElementById("form-add-followup").addEventListener("submit", async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    try {
      await fetchJson("/api/followups", {
        method: "POST",
        body: JSON.stringify(Object.fromEntries(fd.entries())),
      });
      document.getElementById("modal-followup").classList.add("hidden");
      e.target.reset();
      showToast("Follow-up scheduled");
      loadFollowUps();
      loadOverview();
    } catch (err) {
      showToast(err.message);
    }
  });

  document.getElementById("ml-predict-form").addEventListener("submit", async (e) => {
    e.preventDefault();
    const fd = new FormData(e.target);
    const payload = Object.fromEntries(fd.entries());
    payload.age = Number(payload.age);
    payload.years_of_experience = Number(payload.years_of_experience);
    payload.expected_salary_sar = Number(payload.expected_salary_sar);

    const res = await fetchJson("/api/ml/predict", {
      method: "POST",
      body: JSON.stringify(payload),
    });

    const box = document.getElementById("ml-result-box");
    box.classList.remove("hidden");
    box.innerHTML = `
      <div class="ml-probs">
        <div class="ml-prob-box">
          <div class="muted">Shortlist Probability</div>
          <div class="num">${res.shortlist_percentage}%</div>
        </div>
        <div class="ml-prob-box">
          <div class="muted">Hire Probability</div>
          <div class="num">${res.hire_percentage}%</div>
        </div>
        <div class="ml-prob-box">
          <div class="muted">Potential Tier</div>
          <div style="font-size:18px;font-weight:700;margin-top:6px;">${res.potential_tier}</div>
        </div>
      </div>
      <div><strong>Recommended Action:</strong> ${res.recommended_action}</div>
      <div class="muted" style="margin-top:6px;">Drivers: ${res.key_drivers.join(" • ")}</div>
    `;
  });

  document.getElementById("btn-retrain-ml").addEventListener("click", async () => {
    await fetchJson("/api/ml/retrain", { method: "POST" });
    showToast("ML models retrained on latest database");
    loadMLSection();
  });
}

async function refreshAll() {
  await Promise.all([
    loadOverview(),
    loadCandidates(),
    loadFollowUps(),
    loadMLSection(),
    loadSegments(),
  ]);
}

document.addEventListener("DOMContentLoaded", async () => {
  const today = new Date().toISOString().split("T")[0];
  const appDateInput = document.querySelector('#form-add-candidate input[name="application_date"]');
  if (appDateInput) appDateInput.value = today;
  const fuDateInput = document.getElementById("fu-due-date");
  if (fuDateInput) fuDateInput.value = today;

  setupEventListeners();
  try {
    await loadFilterOptions();
    await refreshAll();
  } catch (err) {
    document.getElementById("health-pill").textContent = "API Error";
    document.getElementById("health-pill").className = "pill pill-bad";
    showToast(err.message);
  }
});
