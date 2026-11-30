// Types the "how to get a flag" commands in the hero, then renders leaderboard.json
// (served by the Worker) and refreshes it every 10 s.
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

  // Hero terminal: type each command a character at a time, show the flag, pause, repeat.
  // Each line is a list of [text, class] parts so the handle can be highlighted.
  var SCRIPT = [
    { parts: [["echo \""], ["your_insta_id", "mark"], ["\" > ~/handle.txt"]] },
    { parts: [["# solve the problem 🛠️", "cm"]], pause: 1400 },
    { parts: [["getflag"]] },
    { out: "🚩 B2B-D04-3f9a1c2e" }
  ];
  var CURSOR = '<em class="cursor"></em>';

  function lineHtml(line, chars) {
    if (line.out) return '<span class="out">' + esc(line.out) + "</span>";
    var html = '<span class="ps">$</span> ';
    line.parts.forEach(function (p) {
      var shown = Array.from(p[0]).slice(0, Math.max(0, chars)); // Array.from keeps emoji whole
      chars -= Array.from(p[0]).length;
      if (!shown.length) return;
      var text = esc(shown.join(""));
      html += p[1] === "mark" ? "<mark>" + text + "</mark>" : p[1] ? '<span class="' + p[1] + '">' + text + "</span>" : text;
    });
    return html;
  }

  function lineLength(line) {
    return line.parts.reduce(function (n, p) { return n + Array.from(p[0]).length; }, 0);
  }

  function typeHero() {
    var el = $("typer");
    if (!el) return;
    var done = [];
    var show = function (current) {
      el.innerHTML = done.concat([current]).map(function (h) { return "<div>" + h + "</div>"; }).join("");
    };
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) {
      done = SCRIPT.map(function (l) { return lineHtml(l, Infinity); });
      show('<span class="ps">$</span> ' + CURSOR);
      return;
    }
    var i = 0;
    var chars = 0;
    (function tick() {
      if (i === SCRIPT.length) {
        show('<span class="ps">$</span> ' + CURSOR);
        i = 0;
        done = [];
        return setTimeout(tick, 3500);
      }
      var line = SCRIPT[i];
      if (line.out) {
        done.push(lineHtml(line));
        i++;
        return setTimeout(tick, 400);
      }
      show(lineHtml(line, chars) + CURSOR);
      if (chars < lineLength(line)) {
        chars++;
        return setTimeout(tick, 45 + Math.random() * 70);
      }
      done.push(lineHtml(line, chars));
      chars = 0;
      i++;
      setTimeout(tick, line.pause || 600);
    })();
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
  typeHero();
  start();
})();
