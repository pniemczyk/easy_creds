/* easy_creds — Init Navigator (interactive, the main TUI) */

const INIT_KEYS = [
  // group, key, hint, source(initial)
  { g: "app",                            key: "app.host",                       hint: "url",            src: "unset" },
  { g: "app",                            key: "app.allowed_hosts",              hint: "list",           src: "tmpl" },
  { g: "app",                            key: "app.secret_key_base",            hint: ":secret_key_base", src: "gen", _gen: "hex64" },
  { g: "active_record_encryption",       key: "active_record_encryption.primary_key",          hint: ":ar_encryption", src: "batch", _gen: "hex32" },
  { g: "active_record_encryption",       key: "active_record_encryption.deterministic_key",    hint: ":ar_encryption", src: "batch", _gen: "hex32" },
  { g: "active_record_encryption",       key: "active_record_encryption.key_derivation_salt",  hint: ":ar_encryption", src: "batch", _gen: "hex32" },
  { g: "cors",                           key: "cors.origins",                   hint: "list",           src: "tmpl" },
  { g: "database",                       key: "database.url",                   hint: "uri",            src: "op",   _opVal: "postgres://…@aws-rds.team.dev:5432/lighthouse_dev" },
  { g: "database",                       key: "database.replica_url",           hint: "uri",            src: "unset" },
  { g: "devise",                         key: "devise.secret_key",              hint: ":devise_secret", src: "manual" },
  { g: "sidekiq",                        key: "sidekiq.password",               hint: "secret",         src: "gen", _gen: "hex32" },
  { g: "stripe",                         key: "stripe.publishable_key",         hint: "key",            src: "op" },
  { g: "stripe",                         key: "stripe.secret_key",              hint: "key",            src: "unset" },
  { g: "stripe",                         key: "stripe.webhook_signing_secret",  hint: "secret",         src: "unset" },
];

// Tiny seeded pseudo-random hex so values look real but stable.
function hexish(seed, len) {
  let h = 0; for (let i = 0; i < seed.length; i++) h = (h * 31 + seed.charCodeAt(i)) >>> 0;
  let out = "";
  while (out.length < len) {
    h = (h * 1664525 + 1013904223) >>> 0;
    out += h.toString(16).padStart(8, "0");
  }
  return out.slice(0, len);
}

function valueFor(item) {
  switch (item.src) {
    case "unset": return null;
    case "tmpl":
      if (item.key === "app.allowed_hosts") return "[localhost, .test]";
      if (item.key === "cors.origins") return "[http://localhost:3000]";
      return "<template value>";
    case "gen": return hexish(item.key, item._gen === "hex64" ? 128 : 64);
    case "alt": return hexish(item.key + "alt", 32) + "ABCDxyz9aB";
    case "op":  return item._opVal || hexish(item.key + "op", 64);
    case "manual": return hexish(item.key + "m", 64);
    case "batch": return hexish(item.key, 64);
    default: return null;
  }
}

function ScreenInitNavigator({ theme = "midnight", interactive = true }) {
  const [items, setItems] = React.useState(() => INIT_KEYS.map(x => ({ ...x })));
  const [cursor, setCursor] = React.useState(2); // start on secret_key_base
  const [help, setHelp] = React.useState(false);
  const [toast, setToast] = React.useState(null);
  const [savedAt, setSavedAt] = React.useState(null);

  const setSrc = React.useCallback((idx, src, opts = {}) => {
    setItems(prev => prev.map((it, i) => i === idx ? { ...it, src, ...(opts.gen ? { _gen: opts.gen } : {}) } : it));
  }, []);

  const batchARFill = React.useCallback(() => {
    setItems(prev => prev.map(it =>
      it.key.startsWith("active_record_encryption.") ? { ...it, src: "batch", _gen: "hex32" } : it
    ));
    flash("⚡ active_record_encryption batch filled (3 keys)");
  }, []);
  const fillAllTmpl = () => {
    setItems(prev => prev.map(it => it.src === "unset" ? { ...it, src: "tmpl" } : it));
    flash("▾ all unset keys filled from template");
  };
  const genAllHinted = () => {
    setItems(prev => prev.map(it => (it.hint && it.hint.startsWith(":")) ? { ...it, src: "gen", _gen: it._gen || "hex32" } : it));
    flash("⚡ generated all keys with known hints");
  };
  const fillAllOp = () => {
    setItems(prev => prev.map(it => ({ ...it, src: "op" })));
    flash("☁ pulled values from 1Password for all keys");
  };

  const flash = (msg) => {
    setToast(msg);
    clearTimeout(flash._t); flash._t = setTimeout(() => setToast(null), 1600);
  };

  React.useEffect(() => {
    if (!interactive) return;
    const onKey = (e) => {
      // ignore if focused in input
      if (document.activeElement && /input|textarea/.test(document.activeElement.tagName.toLowerCase())) return;
      const key = e.key;
      const items2 = items;
      if (key === "ArrowDown" || key === "j") { setCursor(c => Math.min(items2.length - 1, c + 1)); e.preventDefault(); }
      else if (key === "ArrowUp" || key === "k") { setCursor(c => Math.max(0, c - 1)); e.preventDefault(); }
      else if (key === "PageDown") { setCursor(c => Math.min(items2.length - 1, c + 10)); e.preventDefault(); }
      else if (key === "PageUp") { setCursor(c => Math.max(0, c - 10)); e.preventDefault(); }
      else if (key === "Home") { setCursor(0); e.preventDefault(); }
      else if (key === "End") { setCursor(items2.length - 1); e.preventDefault(); }
      else if (key === "g") setSrc(cursor, "gen", { gen: items2[cursor]._gen || "hex32" });
      else if (key === "G") setSrc(cursor, "alt");
      else if (key === "t") setSrc(cursor, "tmpl");
      else if (key === "o") setSrc(cursor, "op");
      else if (key === "m") setSrc(cursor, "manual");
      else if (key === "c") setSrc(cursor, "unset");
      else if (key === "b") batchARFill();
      else if (key === "T") fillAllTmpl();
      else if (key === "R") genAllHinted();
      else if (key === "O") fillAllOp();
      else if (key === "s" || key === "S") { setSavedAt(new Date()); flash("✓ saved development.yml.enc"); }
      else if (key === "?" || key === "h") setHelp(h => !h);
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [items, cursor, interactive, setSrc, batchARFill]);

  // Group rendering
  const grouped = React.useMemo(() => {
    const out = []; let last = null;
    items.forEach((it, i) => {
      if (it.g !== last) { out.push({ groupHeader: it.g }); last = it.g; }
      out.push({ ...it, idx: i });
    });
    return out;
  }, [items]);

  const current = items[cursor];
  const value = valueFor(current);
  const filledCount = items.filter(i => i.src !== "unset").length;

  return (
    <Terminal theme={theme} title="easy_creds" subtitle="init navigator" label="init"
      status={savedAt ? <span style={{color:"var(--tui-ok)"}}>● saved {savedAt.toLocaleTimeString()}</span> : <span style={{color:"var(--tui-warn)"}}>● unsaved</span>}
    >
      <TPrompt cwd="~/code/lighthouse-api" env="development">
        <span style={{ color: "var(--tui-fg)" }}>init · development.yml.enc</span>
      </TPrompt>

      <div style={{ display: "flex", gap: 14, height: "calc(100% - 100px)" }}>

        {/* LEFT — key tree */}
        <TPane title="keys" right={`${filledCount}/${items.length} ready`} style={{ flex: 1.1 }}>
          <div style={{ overflow: "auto", maxHeight: "100%", padding: "6px 0" }}>
            {grouped.map((g, i) => {
              if (g.groupHeader) {
                return (
                  <div key={"h" + i} style={{
                    padding: "10px 14px 4px",
                    fontSize: 11, letterSpacing: ".12em",
                    color: "var(--tui-fg-dim)",
                    display: "flex", gap: 6, alignItems: "center",
                  }}>
                    <span style={{ color: "var(--tui-accent)" }}>▾</span>
                    <span>{g.groupHeader}</span>
                    <span style={{ flex: 1, height: 1, background: "var(--tui-border)", marginLeft: 8 }}></span>
                  </div>
                );
              }
              const active = g.idx === cursor;
              const tail = g.key.split(".").slice(1).join(".") || g.key;
              return (
                <div
                  key={g.key}
                  onClick={() => setCursor(g.idx)}
                  style={{
                    display: "flex", alignItems: "center", gap: 10,
                    padding: "5px 14px 5px 20px",
                    background: active ? "var(--tui-selection)" : "transparent",
                    borderLeft: `3px solid ${active ? "var(--tui-accent)" : "transparent"}`,
                    cursor: "pointer",
                  }}>
                  <span style={{ width: 14, color: active ? "var(--tui-accent)" : "var(--tui-fg-deep)", fontWeight: 600 }}>
                    {active ? "›" : " "}
                  </span>
                  <span style={{ flex: 1, color: active ? "var(--tui-fg)" : "var(--tui-fg-dim)" }}>{tail}</span>
                  <Badge kind={g.src} dim={g.src === "unset"} />
                </div>
              );
            })}
          </div>
        </TPane>

        {/* RIGHT — detail / help */}
        <TPane title={help ? "keyboard reference" : "detail"} right={help ? "? to close" : current.key} style={{ flex: 1.4 }} accent>
          {!help && (
            <div style={{ padding: 16, display: "flex", flexDirection: "column", gap: 14, height: "100%" }}>
              {/* Title row */}
              <div>
                <div style={{ fontSize: 11, color: "var(--tui-fg-deep)", letterSpacing: ".2em", textTransform: "uppercase" }}>key</div>
                <div style={{ fontSize: 20, color: "var(--tui-fg)", marginTop: 2, fontWeight: 500 }}>
                  {current.key}
                </div>
                <div style={{ height: 1, background: "var(--tui-border)", margin: "12px 0" }}></div>
              </div>

              {/* Status */}
              <div style={{ display: "grid", gridTemplateColumns: "100px 1fr", rowGap: 10, columnGap: 14, fontSize: 13 }}>
                <Field label="source"><Badge kind={current.src} /></Field>
                <Field label="hint"><span style={{ color: "var(--tui-warn)" }}>{current.hint}</span></Field>
                <Field label="template"><span style={{ color: "var(--tui-fg-dim)" }}>{current.src === "tmpl" ? "from default.yml" : "available"}</span></Field>
                <Field label="1password"><span style={{ color: current.src === "op" ? "var(--tui-accent)" : "var(--tui-fg-dim)" }}>{current.src === "op" ? "✓ matched" : "lookup ready"}</span></Field>
                <Field label="value">
                  {value ? <Masked length={value.length} color={"var(--tui-fg)"} /> : <span style={{ color: "var(--tui-fg-deep)" }}>—</span>}
                </Field>
              </div>

              <div style={{ flex: 1 }}></div>

              {/* Actions panel */}
              <div style={{ borderTop: "1px dashed var(--tui-border-2)", paddingTop: 12 }}>
                <div style={{ fontSize: 11, color: "var(--tui-fg-deep)", letterSpacing: ".22em", textTransform: "uppercase", marginBottom: 8 }}>actions</div>
                <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 6 }}>
                  <KbHint k="g" label="generate" />
                  <KbHint k="t" label="use template" />
                  <KbHint k="G" label="alt generate" />
                  <KbHint k="o" label="from 1Password" />
                  <KbHint k="m" label="manual entry" />
                  <KbHint k="c" label="clear" />
                  {current.key.startsWith("active_record_encryption.") && (
                    <KbHint k="b" label="AR batch (×3)" accent />
                  )}
                  <KbHint k="s" label="save & write .enc" accent />
                </div>
              </div>
            </div>
          )}

          {help && (
            <div style={{ padding: 16, columnCount: 2, columnGap: 18, fontSize: 13 }}>
              {[
                ["↑/↓ · k/j", "Move cursor"],
                ["PgUp/PgDn", "Jump 10 rows"],
                ["Home/End", "First / last entry"],
                ["g", "Generate value (default for hint)"],
                ["G", "Alt generate (hex64)"],
                ["b", "AR encryption batch fill"],
                ["t", "Use template placeholder"],
                ["o", "Use 1Password value"],
                ["m", "Manual entry (hidden input)"],
                ["c", "Clear / reset to unset"],
                ["T", "Template-fill ALL unset"],
                ["R", "Generate ALL hinted keys"],
                ["O", "Fill ALL from 1Password"],
                ["s · S", "Save and write .yml.enc"],
                ["q · Esc", "Quit (confirms if dirty)"],
                ["? · h", "Toggle this help"],
              ].map(([k, l]) => (
                <div key={k} style={{ display: "flex", gap: 10, breakInside: "avoid", padding: "5px 0" }}>
                  <span style={{ minWidth: 100, color: "var(--tui-accent)" }}>{k}</span>
                  <span style={{ color: "var(--tui-fg-dim)" }}>{l}</span>
                </div>
              ))}
            </div>
          )}
        </TPane>
      </div>

      {/* Bulk-fill quick palette */}
      <div style={{ display: "flex", alignItems: "center", gap: 12, padding: "10px 0 0", fontSize: 12, color: "var(--tui-fg-dim)" }}>
        <Progress value={filledCount} total={items.length} width={18} />
        <span style={{ marginLeft: "auto" }}>bulk:</span>
        <BulkBtn k="T" label="template" />
        <BulkBtn k="R" label="generate" />
        <BulkBtn k="O" label="1password" />
        {toast && <span style={{ marginLeft: 10, color: "var(--tui-ok)" }}>{toast}</span>}
      </div>

      <HintStrip
        items={[
          { k: "g", label: "gen" },
          { k: "t", label: "tmpl" },
          { k: "o", label: "1pw" },
          { k: "m", label: "manual" },
          { k: "b", label: "AR batch" },
          { k: "s", label: "save" },
          { k: "?", label: help ? "hide help" : "help" },
        ]}
        right={interactive ? <span style={{ color: "var(--tui-ok)" }}>● live — click here, then press keys</span> : <span>preview</span>}
      />
    </Terminal>
  );
}

function Field({ label, children }) {
  return (
    <>
      <div style={{ color: "var(--tui-fg-deep)", fontSize: 11, letterSpacing: ".16em", textTransform: "uppercase", paddingTop: 2 }}>{label}</div>
      <div>{children}</div>
    </>
  );
}
function KbHint({ k, label, accent }) {
  return (
    <div style={{ display: "flex", alignItems: "center", gap: 8, padding: "4px 8px", borderRadius: 6,
      background: accent ? "color-mix(in srgb, var(--tui-accent) 14%, transparent)" : "var(--tui-pane-2)",
      border: `1px solid ${accent ? "var(--tui-accent)" : "var(--tui-border)"}`,
    }}>
      <Kbd accent={accent}>{k}</Kbd>
      <span style={{ fontSize: 13, color: accent ? "var(--tui-accent)" : "var(--tui-fg-dim)" }}>{label}</span>
    </div>
  );
}
function BulkBtn({ k, label }) {
  return (
    <span style={{ display: "inline-flex", alignItems: "center", gap: 6, padding: "2px 8px", borderRadius: 5, border: "1px solid var(--tui-border)", background: "var(--tui-pane-2)" }}>
      <Kbd accent>{k}</Kbd>
      <span style={{ color: "var(--tui-fg-dim)" }}>{label}</span>
    </span>
  );
}

Object.assign(window, { ScreenInitNavigator, INIT_KEYS, hexish, valueFor });
