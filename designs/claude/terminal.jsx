/* easy_creds — Terminal UI primitives
   All output is themed via tokens declared in themes.css.
   Box-drawing uses real unicode glyphs so it stays editable.
*/

const tStyles = {
  // Inline registered once via <style> in index.html
};

// ── Window chrome (terminal frame) ───────────────────────────────
function Terminal({ title, subtitle, theme = "midnight", width, height, scanlines = true, children, label, status }) {
  return (
    <div
      className={`tui theme-${theme}`}
      style={{
        width: width || "100%",
        height: height || "100%",
        fontFamily: "var(--tui-font)",
        background: "var(--tui-bg)",
        color: "var(--tui-fg)",
        borderRadius: "var(--tui-radius)",
        boxShadow: "var(--tui-shadow)",
        overflow: "hidden",
        position: "relative",
        display: "flex",
        flexDirection: "column",
        fontSize: 14,
        lineHeight: "var(--tui-line-h)",
        border: "1px solid var(--tui-border)",
      }}
    >
      {/* Title bar */}
      <div style={{
        height: 36,
        display: "flex",
        alignItems: "center",
        padding: "0 14px",
        borderBottom: "1px solid var(--tui-border)",
        background: "var(--tui-bg-deep)",
        gap: 10,
        flexShrink: 0,
      }}>
        <div style={{ display: "flex", gap: 6 }}>
          <span style={{ width: 11, height: 11, borderRadius: "50%", background: "var(--tui-err)", opacity: .85 }}></span>
          <span style={{ width: 11, height: 11, borderRadius: "50%", background: "var(--tui-warn)", opacity: .85 }}></span>
          <span style={{ width: 11, height: 11, borderRadius: "50%", background: "var(--tui-ok)", opacity: .85 }}></span>
        </div>
        <div style={{ flex: 1, textAlign: "center", fontSize: 12, color: "var(--tui-fg-dim)", letterSpacing: ".02em" }}>
          {title || "easy_creds"} {subtitle && <span style={{ color: "var(--tui-fg-deep)" }}> — {subtitle}</span>}
        </div>
        <div style={{ fontSize: 11, color: "var(--tui-fg-deep)" }}>{status || "● live"}</div>
      </div>

      {/* Body */}
      <div style={{
        flex: 1,
        position: "relative",
        padding: "var(--tui-pad)",
        overflow: "hidden",
        background: "var(--tui-bg)",
      }}>
        {scanlines && (
          <div style={{
            position: "absolute", inset: 0, pointerEvents: "none",
            background: "repeating-linear-gradient(0deg, var(--tui-scanline) 0 1px, transparent 1px 3px)",
            mixBlendMode: "overlay",
            zIndex: 1,
          }} />
        )}
        <div style={{ position: "relative", height: "100%", zIndex: 2 }}>
          {children}
        </div>
      </div>

      {label && (
        <div style={{
          position: "absolute", top: 10, right: 14,
          fontSize: 10, letterSpacing: ".18em", textTransform: "uppercase",
          color: "var(--tui-fg-deep)", fontWeight: 500,
        }}>{label}</div>
      )}
    </div>
  );
}

// ── Title row inside body ───────────────────────────────────────
function TPrompt({ user = "amber", host = "macbook", cwd, env, children }) {
  return (
    <div style={{ fontSize: 13, color: "var(--tui-fg-dim)", marginBottom: 8 }}>
      <span style={{ color: "var(--tui-accent-2)" }}>{user}</span>
      <span style={{ color: "var(--tui-fg-deep)" }}>@</span>
      <span style={{ color: "var(--tui-accent)" }}>{host}</span>
      {cwd && <> <span style={{ color: "var(--tui-fg-deep)" }}>in</span> <span style={{ color: "var(--tui-ok)" }}>{cwd}</span></>}
      {env && <> <span style={{ color: "var(--tui-fg-deep)" }}>on</span> <span style={{ color: "var(--tui-warn)" }}>⎇ {env}</span></>}
      {children && <> <span style={{ color: "var(--tui-fg-deep)" }}>›</span> {children}</>}
    </div>
  );
}

// ── Box-drawn pane with optional caption ───────────────────────
function TPane({ title, right, children, flex = 1, accent, style, minHeight }) {
  return (
    <div style={{
      flex,
      minHeight,
      border: `1px solid ${accent ? "var(--tui-accent)" : "var(--tui-border)"}`,
      borderRadius: 10,
      background: "var(--tui-pane)",
      display: "flex",
      flexDirection: "column",
      overflow: "hidden",
      position: "relative",
      ...(style || {}),
    }}>
      {title && (
        <div style={{
          padding: "8px 14px",
          borderBottom: "1px solid var(--tui-border)",
          background: "var(--tui-pane-2)",
          fontSize: 11,
          letterSpacing: ".18em",
          textTransform: "uppercase",
          color: accent ? "var(--tui-accent)" : "var(--tui-fg-dim)",
          display: "flex",
          alignItems: "center",
          justifyContent: "space-between",
        }}>
          <span>{title}</span>
          {right && <span style={{ color: "var(--tui-fg-deep)", textTransform: "none", letterSpacing: 0 }}>{right}</span>}
        </div>
      )}
      <div style={{ flex: 1, overflow: "hidden", position: "relative" }}>
        {children}
      </div>
    </div>
  );
}

// ── Section divider ────────────────────────────────────────────
function TDivider({ label }) {
  return (
    <div style={{
      display: "flex", alignItems: "center", gap: 10,
      color: "var(--tui-fg-deep)", fontSize: 11,
      letterSpacing: ".22em", textTransform: "uppercase",
      margin: "14px 0 8px",
    }}>
      <span>──</span>
      <span>{label}</span>
      <span style={{ flex: 1, height: 1, background: "var(--tui-border)" }}></span>
    </div>
  );
}

// ── A keyboard cap glyph ──────────────────────────────────────
function Kbd({ children, accent }) {
  return (
    <span style={{
      display: "inline-flex",
      alignItems: "center",
      justifyContent: "center",
      minWidth: 22,
      height: 22,
      padding: "0 6px",
      borderRadius: 5,
      border: "1px solid var(--tui-border-2)",
      background: "var(--tui-pane-2)",
      color: accent ? "var(--tui-accent)" : "var(--tui-fg)",
      fontSize: 12,
      fontFamily: "var(--tui-font)",
      lineHeight: 1,
      boxShadow: "inset 0 -1px 0 rgba(0,0,0,.25)",
    }}>{children}</span>
  );
}

// ── Source badge for credential keys ──────────────────────────
const BADGES = {
  unset:   { glyph: "○", color: "var(--tui-fg-deep)", label: "unset" },
  tmpl:    { glyph: "▾", color: "var(--tui-fg-dim)",  label: "tmpl" },
  gen:     { glyph: "⚡", color: "var(--tui-warn)",    label: "gen" },
  alt:     { glyph: "⚡", color: "var(--tui-accent-2)",label: "alt" },
  op:      { glyph: "☁", color: "var(--tui-accent)",  label: "1pwd" },
  manual:  { glyph: "✎", color: "var(--tui-ok)",      label: "manual" },
  batch:   { glyph: "⚡", color: "var(--tui-accent)",  label: "batch" },
};
function Badge({ kind, dim }) {
  const b = BADGES[kind] || BADGES.unset;
  return (
    <span style={{
      display: "inline-flex", alignItems: "center", gap: 5,
      color: dim ? "var(--tui-fg-deep)" : b.color,
      fontSize: 12, fontVariantNumeric: "tabular-nums",
    }}>
      <span style={{ fontSize: 14, lineHeight: 1 }}>{b.glyph}</span>
      <span style={{ letterSpacing: ".06em" }}>{b.label}</span>
    </span>
  );
}

// ── A selectable menu row ─────────────────────────────────────
function MenuRow({ active, glyph, label, hint, right, kbd, dim, onClick }) {
  return (
    <div
      onClick={onClick}
      style={{
        display: "flex",
        alignItems: "center",
        padding: "6px 12px",
        gap: 12,
        cursor: onClick ? "pointer" : "default",
        background: active ? "var(--tui-selection)" : "transparent",
        borderLeft: `3px solid ${active ? "var(--tui-accent)" : "transparent"}`,
        color: dim ? "var(--tui-fg-deep)" : "var(--tui-fg)",
        fontSize: 14,
        lineHeight: 1.5,
      }}>
      <span style={{ width: 14, color: active ? "var(--tui-accent)" : "var(--tui-fg-deep)", fontWeight: 600 }}>
        {active ? "›" : (glyph || " ")}
      </span>
      <span style={{ flex: 1, fontWeight: active ? 500 : 400 }}>{label}</span>
      {hint && <span style={{ color: "var(--tui-fg-deep)", fontSize: 12 }}>{hint}</span>}
      {right && <span style={{ color: "var(--tui-fg-dim)", fontSize: 12 }}>{right}</span>}
      {kbd && <Kbd>{kbd}</Kbd>}
    </div>
  );
}

// ── Spinner ────────────────────────────────────────────────────
function Spinner({ label, color }) {
  return (
    <span style={{ display: "inline-flex", alignItems: "center", gap: 8, color: color || "var(--tui-accent)" }}>
      <span className="tui-spin" style={{ display: "inline-block", width: 14, textAlign: "center" }}>⠋</span>
      <span>{label}</span>
    </span>
  );
}

// ── Progress bar (block characters) ───────────────────────────
function Progress({ value, total, width = 20, color, label }) {
  const pct = Math.max(0, Math.min(1, value / total));
  const filled = Math.round(pct * width);
  return (
    <span style={{ fontFamily: "var(--tui-font)", color: "var(--tui-fg-dim)", whiteSpace: "nowrap" }}>
      <span style={{ color: color || "var(--tui-accent)" }}>{"█".repeat(filled)}</span>
      <span style={{ color: "var(--tui-border-2)" }}>{"░".repeat(width - filled)}</span>
      {label && <> &nbsp;<span style={{ color: "var(--tui-fg)" }}>{label}</span></>}
      {!label && <> &nbsp;<span style={{ color: "var(--tui-fg)" }}>{value}/{total}</span></>}
    </span>
  );
}

// ── Status pill ───────────────────────────────────────────────
function Pill({ kind = "info", children, glyph }) {
  const c = {
    ok:   "var(--tui-ok)",
    warn: "var(--tui-warn)",
    err:  "var(--tui-err)",
    info: "var(--tui-accent)",
    dim:  "var(--tui-fg-deep)",
  }[kind] || "var(--tui-fg)";
  return (
    <span style={{
      display: "inline-flex", alignItems: "center", gap: 6,
      padding: "2px 8px",
      border: `1px solid ${c}`,
      color: c,
      borderRadius: 4,
      fontSize: 11,
      letterSpacing: ".06em",
      lineHeight: 1.4,
      background: "color-mix(in srgb, var(--tui-pane) 70%, transparent)",
    }}>
      {glyph && <span>{glyph}</span>}
      <span>{children}</span>
    </span>
  );
}

// ── Footer key-hint strip ─────────────────────────────────────
function HintStrip({ items, right }) {
  return (
    <div style={{
      display: "flex", alignItems: "center",
      gap: 18, flexWrap: "wrap",
      padding: "10px 14px",
      borderTop: "1px solid var(--tui-border)",
      background: "var(--tui-bg-deep)",
      fontSize: 12, color: "var(--tui-fg-dim)",
      flexShrink: 0,
    }}>
      {items.map((it, i) => (
        <span key={i} style={{ display: "inline-flex", alignItems: "center", gap: 6 }}>
          <Kbd accent>{it.k}</Kbd>
          <span>{it.label}</span>
        </span>
      ))}
      {right && <span style={{ marginLeft: "auto", color: "var(--tui-fg-deep)" }}>{right}</span>}
    </div>
  );
}

// ── Masked value display ──────────────────────────────────────
function Masked({ length = 40, color }) {
  return (
    <span style={{ color: color || "var(--tui-fg-dim)", letterSpacing: 1 }}>
      {"•".repeat(Math.min(length, 28))}
      <span style={{ color: "var(--tui-fg-deep)", marginLeft: 8, fontSize: 11 }}>({length} chars)</span>
    </span>
  );
}

// ── Blinking caret ────────────────────────────────────────────
function Caret() {
  return <span className="tui-caret" style={{
    display: "inline-block", width: "0.55em", height: "1em",
    background: "var(--tui-cursor)", verticalAlign: "-2px", marginLeft: 2,
  }} />;
}

// Export
Object.assign(window, {
  Terminal, TPrompt, TPane, TDivider, Kbd, Badge, MenuRow,
  Spinner, Progress, Pill, HintStrip, Masked, Caret, BADGES,
});
