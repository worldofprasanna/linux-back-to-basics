// Renders leaderboard.json (served by the Worker) and refreshes it every 10 s.
(function () {
  "use strict";

  var REFRESH_MS = 10000;
  var DAYS = 10;
  var MEDALS = ["🥇", "🥈", "🥉"];
  var lastPoints = null; // name -> points from the previous render
  var timer = null;

  var $ = function (id) { return document.getElementById(id); };

  function esc(s) {
    return String(s).replace(/[&<>"']/g, function (c) {
      return { "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" }[c];
    });
  }

  function dots(days) {
    var on = {};
    (days || []).forEach(function (d) { on[d] = true; });
    var html = "";
    for (var d = 1; d <= DAYS; d++) html += '<i class="' + (on[d] ? "on" : "") + '" title="Day ' + d + '"></i>';
    return html;
  }

  // Count a number up from its current value.
  function countTo(el, target) {
    var from = Number(el.textContent) || 0;
    if (from === target) return;
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) { el.textContent = target; return; }
    var start = performance.now();
    (function step(now) {
      var t = Math.min(1, (now - start) / 700);
      el.textContent = Math.round(from + (target - from) * (1 - Math.pow(1 - t, 3)));
      if (t < 1) requestAnimationFrame(step);
    })(start);
  }

  function renderLeader(top) {
    var p = top[0];
    if (!p) return;
    $("leader-icon").textContent = "🏆";
    $("leader-name").textContent = p.name;
    $("leader-meta").textContent = p.points + " points · " + p.days.length + "/" + DAYS + " days solved";
  }

  function renderTable(top) {
    var body = $("top10");
    if (!top.length) {
      body.innerHTML = '<tr class="empty"><td colspan="4">No one on the board yet. DM your flag with YES to be the first!</td></tr>';
      lastPoints = {};
      return;
    }
    var now = {};
    body.innerHTML = top.map(function (p) {
      now[p.name] = p.points;
      var cls = "";
      if (lastPoints) {
        if (!(p.name in lastPoints)) cls = "in flash";
        else if (lastPoints[p.name] !== p.points) cls = "flash";
      }
      return (
        '<tr class="' + cls + '">' +
        '<td class="rank">' + (MEDALS[p.rank - 1] || p.rank) + "</td>" +
        '<td><div class="name">' + esc(p.name) + '</div><div class="dots mobile-dots">' + dots(p.days) + "</div></td>" +
        '<td class="hide-sm"><div class="dots">' + dots(p.days) + "</div></td>" +
        '<td class="points">' + p.points + "</td>" +
        "</tr>"
      );
    }).join("");
    lastPoints = now;
  }

  function renderBars(perDay) {
    var max = Math.max.apply(null, perDay.map(function (d) { return d.solves; }).concat([1]));
    var el = $("bars");
    if (!el.children.length) {
      el.innerHTML = perDay.map(function (d) {
        return '<div class="bar"><span class="v">0</span><div class="fill"></div><span class="d">D' + d.day + "</span></div>";
      }).join("");
    }
    perDay.forEach(function (d, i) {
      var bar = el.children[i];
      if (!bar) return;
      bar.querySelector(".v").textContent = d.solves;
      bar.querySelector(".fill").style.height = Math.round((d.solves / max) * 100) + "%";
      bar.title = "Day " + d.day + ": " + d.solves + " solves";
    });
  }

  function renderWall(finishers) {
    var el = $("wall");
    var key = finishers.join("\n");
    if (el.dataset.key === key) return;
    el.dataset.key = key;
    el.innerHTML = finishers.length
      ? finishers.map(function (n, i) { return '<span class="chip" style="animation-delay:' + i * 40 + 'ms">🎉 ' + esc(n) + "</span>"; }).join("")
      : '<p class="muted">No finishers yet. Will you be the first?</p>';
  }

  function render(data) {
    var top = data.top10 || [];
    var stats = data.stats || {};
    var perDay = stats.solves_per_day || [];
    renderLeader(top);
    renderTable(top);
    renderBars(perDay);
    renderWall(data.finishers || []);
    countTo($("st-players"), stats.total_players || 0);
    countTo($("st-finishers"), stats.total_finishers || 0);
    countTo($("st-solves"), perDay.reduce(function (s, d) { return s + d.solves; }, 0));
  }

  function setLive(ok) {
    $("live").className = "live " + (ok ? "ok" : "err");
    var t = new Date().toLocaleTimeString([], { hour: "2-digit", minute: "2-digit", second: "2-digit" });
    $("live-text").textContent = ok ? "Live · updated " + t : "Reconnecting…";
  }

  function refresh() {
    return fetch("leaderboard.json", { cache: "no-store" })
      .then(function (r) {
        if (!r.ok) throw new Error("HTTP " + r.status);
        return r.json();
      })
      .then(function (data) { render(data); setLive(true); })
      .catch(function () {
        setLive(false);
        if (lastPoints === null) $("top10").innerHTML = '<tr class="empty"><td colspan="4">Couldn\'t load the leaderboard. Retrying…</td></tr>';
      });
  }

  function start() {
    if (timer) return;
    refresh();
    timer = setInterval(refresh, REFRESH_MS);
  }

  function stop() {
    clearInterval(timer);
    timer = null;
  }

  // Don't poll in background tabs; catch up as soon as the tab is visible again.
  document.addEventListener("visibilitychange", function () {
    if (document.hidden) stop(); else start();
  });
  start();
})();
