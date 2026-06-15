/* easy_creds — diff, doctor, templates, settings */

// ═══════════════════════════════════════════════════════════════════
// DIFF / PUSH-PULL TABLE
// ═══════════════════════════════════════════════════════════════════
function ScreenDiff({ theme = "midnight" }) {
  const rows = [
    { k: "app.host",                       l: "lighthouse.dev",                  r: "lighthouse.dev",                        status: "same" },
    { k: "app.allowed_hosts",              l: "[localhost, lighthouse.dev]",     r: "[localhost, lighthouse.dev, .test]",    status: "differ" },
    { k: "app.secret_key_base",            l: "•••••••••••• 128 chars",          r: "•••••••••••• 128 chars",                status: "same", masked: true },
    { k: "active_record_encryption.primary_key", l: "•••• 64 chars",            r: "•••• 64 chars",                          status: "same", masked: true },
    { k: "active_record_encryption.deterministic_key", l: "•••• 64 chars",      r: "•••• 64 chars",                          status: "same", masked: true },
    { k: "active_record_encryption.key_derivation_salt", l: "•••• 64 chars",    r: "•••• 64 chars",                          status: "same", masked: true },
    { k: "cors.origins",                   l: "[http://localhost:3000]",         r: "[http://localhost:3000, https://lighthouse.dev]", status: "differ" },
    { k: "database.url",                   l: "—",                                r: "postgres://…@aws-rds.dev/lighthouse_dev", status: "remote_only" },
    { k: "database.replica_url",           l: "postgres://…@replica.dev/lh",      r: "—",                                      status: "local_only" },
    { k: "devise.secret_key",              l: "•••• 64 chars",                    r: "•••• 64 chars",                          status: "same", masked: true },
    { k: "sidekiq.password",               l: "•••• 32 chars",                    r: "•••• 28 chars",                          status: "differ", masked: true },
    { k: "stripe.publishable_key",         l: "pk_test_a91b…",                    r: "pk_test_a91b…",                          status: "same" },
    { k: "stripe.secret_key",              l: "sk_test_92f0…",                    r: "sk_test_92f0…",                          status: "same" },
    { k: "stripe.webhook_signing_secret",  l: "whsec_aa…",                        r: "whsec_aa…",                              status: "same" },
  ];
  const [pick, setPick] = React.useState("apply"); // apply | review | cancel
  const counts = rows.reduce((a, r) => { a[r.status] = (a[r.status]||0)+1; return a; }, {});
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="push · review" label="diff">
      <TPrompt cwd="~/code/lighthouse-api" env="development">
        <span style={{ color: "var(--tui-fg)" }}>push</span> <span style={{ color: "var(--tui-fg-deep)" }}>local → 1Password</span>
      </TPrompt>

      <div style={{ display: "flex", gap: 10, margin: "10px 0 14px", flexWrap: "wrap" }}>
        <Pill kind="dim" glyph="≡">{rows.length} keys</Pill>
        <Pill kind="ok" glyph="=">{counts.same || 0} same</Pill>
        <Pill kind="warn" glyph="~">{counts.differ || 0} differ</Pill>
        <Pill kind="info" glyph="←">{counts.local_only || 0} local only</Pill>
        <Pill kind="info" glyph="→">{counts.remote_only || 0} remote only</Pill>
        <span style={{ marginLeft: "auto" }}>
          <Spinner label="signed in as amber · vault easy_creds" />
        </span>
      </div>

      <TPane title="diff" right="local → 1password">
        <div style={{ display: "grid", gridTemplateColumns: "30px 1.5fr 1fr 12px 1fr 80px", fontSize: 13 }}>
          <Header />
          {rows.map((r, i) => <DiffRow key={r.k} {...r} zebra={i % 2 === 1} />)}
        </div>
      </TPane>

      {/* Choice strip */}
      <div style={{ display: "flex", gap: 10, margin: "14px 0 0" }}>
        <Choice kbd="A" label="apply all" hint="take everything from local" accent={pick === "apply"} onClick={() => setPick("apply")} />
        <Choice kbd="R" label="review key by key" hint="step through differences" accent={pick === "review"} onClick={() => setPick("review")} />
        <Choice kbd="X" label="cancel" hint="do nothing" accent={pick === "cancel"} onClick={() => setPick("cancel")} />
      </div>

      <HintStrip
        items={[
          { k: "A", label: "apply" },
          { k: "R", label: "review" },
          { k: "X", label: "cancel" },
          { k: "↑↓", label: "scroll" },
          { k: ".key", label: "syncs as secure note" },
        ]}
        right={<Pill kind="warn">! write requires confirmation</Pill>}
      />
    </Terminal>
  );
}

function Header() {
  const cell = { padding: "8px 10px", color: "var(--tui-fg-deep)", fontSize: 10, letterSpacing: ".16em", textTransform: "uppercase", borderBottom: "1px solid var(--tui-border)", background: "var(--tui-pane-2)" };
  return (
    <>
      <div style={cell}></div>
      <div style={cell}>key</div>
      <div style={cell}>local</div>
      <div style={cell}></div>
      <div style={cell}>1password</div>
      <div style={cell}>status</div>
    </>
  );
}
function DiffRow({ k, l, r, status, masked, zebra }) {
  const color = {
    same: "var(--tui-fg-deep)",
    differ: "var(--tui-warn)",
    local_only: "var(--tui-accent-2)",
    remote_only: "var(--tui-accent)",
  }[status];
  const arrow = {
    same: "=",
    differ: "≠",
    local_only: "→",
    remote_only: "←",
  }[status];
  const label = {
    same: "same",
    differ: "differ",
    local_only: "+ local",
    remote_only: "+ remote",
  }[status];
  const cellBase = { padding: "7px 10px", fontSize: 13, borderBottom: "1px solid var(--tui-border)", background: zebra ? "color-mix(in srgb, var(--tui-pane-2) 60%, transparent)" : "transparent" };
  return (
    <>
      <div style={{ ...cellBase, color, textAlign: "center" }}>{arrow}</div>
      <div style={{ ...cellBase, color: "var(--tui-fg)", fontFamily: "var(--tui-font)" }}>{k}</div>
      <div style={{ ...cellBase, color: status === "remote_only" ? "var(--tui-fg-deep)" : (masked ? "var(--tui-fg-dim)" : "var(--tui-fg)") }}>{l}</div>
      <div style={{ ...cellBase, color, textAlign: "center" }}>{arrow}</div>
      <div style={{ ...cellBase, color: status === "local_only" ? "var(--tui-fg-deep)" : (masked ? "var(--tui-fg-dim)" : "var(--tui-fg)") }}>{r}</div>
      <div style={{ ...cellBase, color }}>{label}</div>
    </>
  );
}
function Choice({ kbd, label, hint, accent, onClick }) {
  return (
    <div onClick={onClick} style={{
      flex: 1, padding: "12px 14px", borderRadius: 10,
      border: `1px solid ${accent ? "var(--tui-accent)" : "var(--tui-border)"}`,
      background: accent ? "color-mix(in srgb, var(--tui-accent) 10%, var(--tui-pane))" : "var(--tui-pane)",
      cursor: "pointer", display: "flex", alignItems: "center", gap: 12,
    }}>
      <Kbd accent={accent}>{kbd}</Kbd>
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 14, color: accent ? "var(--tui-accent)" : "var(--tui-fg)" }}>{label}</div>
        <div style={{ fontSize: 11, color: "var(--tui-fg-deep)" }}>{hint}</div>
      </div>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════════
// DOCTOR / STATUS
// ═══════════════════════════════════════════════════════════════════
function ScreenDoctor({ theme = "midnight" }) {
  const checks = [
    { k: "ok",   label: "op CLI installed",        sub: "v2.30.1 · /opt/homebrew/bin/op" },
    { k: "ok",   label: "1Password signed in",     sub: "amber@team.dev · vault easy_creds" },
    { k: "ok",   label: "config.yml valid",        sub: "schema 2 · 14 templates indexed" },
    { k: "ok",   label: "project detected",        sub: "Rails 7.1 · lighthouse-api" },
    { k: "warn", label: "git remote present",      sub: "git@github.com:team/lighthouse-api.git — fetched 4d ago" },
    { k: "ok",   label: "encryption key readable", sub: "config/credentials/development.key (0600)" },
    { k: "warn", label: "local overlay missing",   sub: "development_local.yml.enc not yet initialised — easy_creds local init" },
    { k: "ok",   label: ".gitignore protected",    sub: "*.key entry verified" },
  ];
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="doctor" label="doctor">
      <TPrompt cwd="~/code/lighthouse-api"><span style={{ color: "var(--tui-fg)" }}>$ easy_creds doctor</span></TPrompt>

      <div style={{ display: "flex", gap: 14, margin: "10px 0 14px" }}>
        <StatCard glyph="✓" label="overall" value="healthy" sub="2 hints" ok />
        <StatCard glyph="⌬" label="env" value="development" sub="auto-detected" accent />
        <StatCard glyph="☁" label="provider" value="onepassword" sub="op CLI 2.30.1" />
        <StatCard glyph="⏱" label="latency" value="84 ms" sub="op whoami" />
      </div>

      <TPane title="checks" right="6 ok · 2 hints">
        <div>
          {checks.map((c, i) => <CheckRow key={i} {...c} />)}
        </div>
      </TPane>

      <div style={{ display: "flex", gap: 10, marginTop: 14 }}>
        <ActionTile kbd="r" glyph="↻" title="run again" hint="re-check all systems" />
        <ActionTile kbd="l" glyph="⊞" title="init local overlay" hint="fix warn · creates _local.yml.enc" />
        <ActionTile kbd="o" glyph="⎘" title="copy report" hint="markdown summary" />
        <ActionTile kbd="q" glyph="⏻" title="back" hint="return to session" dim />
      </div>

      <HintStrip
        items={[{k:"r",label:"run again"},{k:"l",label:"init local"},{k:"o",label:"copy"},{k:"q",label:"back"}]}
        right={<span>last run · just now</span>}
      />
    </Terminal>
  );
}
function CheckRow({ k, label, sub }) {
  const map = {
    ok:   { g: "✓", c: "var(--tui-ok)",   tag: "OK"   },
    warn: { g: "!", c: "var(--tui-warn)", tag: "HINT" },
    err:  { g: "✕", c: "var(--tui-err)",  tag: "FAIL" },
  };
  const m = map[k];
  return (
    <div style={{
      display: "flex", alignItems: "center", gap: 14,
      padding: "10px 16px",
      borderBottom: "1px solid var(--tui-border)",
    }}>
      <span style={{
        width: 26, height: 26, borderRadius: "50%",
        border: `1px solid ${m.c}`, color: m.c,
        display: "inline-flex", alignItems: "center", justifyContent: "center",
        fontSize: 14,
      }}>{m.g}</span>
      <div style={{ flex: 1 }}>
        <div style={{ fontSize: 14 }}>{label}</div>
        <div style={{ fontSize: 11, color: "var(--tui-fg-deep)" }}>{sub}</div>
      </div>
      <Pill kind={k === "ok" ? "ok" : k === "warn" ? "warn" : "err"}>{m.tag}</Pill>
    </div>
  );
}

// ═══════════════════════════════════════════════════════════════════
// TEMPLATES LIBRARY
// ═══════════════════════════════════════════════════════════════════
function ScreenTemplates({ theme = "midnight" }) {
  const templates = [
    { name: "default-beastmode", bundled: true, isDefault: true, keys: 14,
      desc: "app · cors · db · secrets · stripe — staging variants commented inline" },
    { name: "rails-fullstack",   bundled: true, keys: 22,
      desc: "Full Rails app: secret_key_base, AR encryption, Devise, Sidekiq, AWS S3, Stripe" },
    { name: "rails-api",         bundled: true, keys: 9,
      desc: "Slim API: secret_key_base, AR encryption, database, jwt" },
    { name: "microservice-minimal", bundled: true, keys: 4,
      desc: "Bare-minimum service secrets (URL · API key · queue · logs)" },
    { name: "lighthouse-custom", bundled: false, keys: 18,
      desc: "Team override — adds Plaid, Twilio, Segment" },
    { name: "ferment-payments",  bundled: false, keys: 12,
      desc: "Stripe Connect + Plaid for ferment-payments" },
  ];
  const [active, setActive] = React.useState(0);
  const t = templates[active];
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="templates" label="templates">
      <TPrompt><span style={{ color: "var(--tui-fg)" }}>$ easy_creds templates</span></TPrompt>

      <div style={{ display: "flex", gap: 14, height: "calc(100% - 90px)" }}>
        <TPane title="library" right={`${templates.length} total`} style={{ flex: 1 }}>
          <div style={{ padding: "10px 14px 6px", fontSize: 10, letterSpacing: ".22em", textTransform: "uppercase", color: "var(--tui-fg-deep)" }}>── bundled ──</div>
          {templates.filter(t => t.bundled).map((t) => {
            const idx = templates.indexOf(t);
            return <TemplateRow key={t.name} t={t} active={idx === active} onClick={() => setActive(idx)} />;
          })}
          <div style={{ padding: "12px 14px 6px", fontSize: 10, letterSpacing: ".22em", textTransform: "uppercase", color: "var(--tui-fg-deep)" }}>── user ──</div>
          {templates.filter(t => !t.bundled).map((t) => {
            const idx = templates.indexOf(t);
            return <TemplateRow key={t.name} t={t} active={idx === active} onClick={() => setActive(idx)} />;
          })}
          <div style={{ padding: "16px 14px", borderTop: "1px dashed var(--tui-border-2)", marginTop: 6 }}>
            <Kbd accent>n</Kbd> <span style={{ color: "var(--tui-fg-dim)", marginLeft: 6, fontSize: 13 }}>new template…</span>
          </div>
        </TPane>

        <TPane title="preview" right={t.name} accent style={{ flex: 1.3 }}>
          <div style={{ padding: 16, display: "flex", flexDirection: "column", gap: 12, height: "100%" }}>
            <div>
              <div style={{ fontSize: 19, fontWeight: 500 }}>{t.name}</div>
              <div style={{ fontSize: 12, color: "var(--tui-fg-deep)" }}>{t.desc}</div>
            </div>
            <div style={{ display: "flex", gap: 8 }}>
              {t.bundled && <Pill kind="info">bundled</Pill>}
              {!t.bundled && <Pill kind="dim">user</Pill>}
              {t.isDefault && <Pill kind="ok">[default]</Pill>}
              <Pill kind="warn">{t.keys} keys</Pill>
            </div>

            <pre style={{
              flex: 1, margin: 0, padding: 12, borderRadius: 8,
              background: "var(--tui-bg-deep)", border: "1px solid var(--tui-border)",
              fontSize: 12, lineHeight: "18px",
              color: "var(--tui-fg-dim)", overflow: "auto",
              fontFamily: "var(--tui-font)",
            }}>{templatePreview(t.name)}</pre>

            <div style={{ display: "flex", gap: 6, flexWrap: "wrap" }}>
              <Kbb k="↵" label="use this" accent />
              <Kbb k="d" label="set default" />
              <Kbb k="e" label="edit ($EDITOR)" disabled={t.bundled} />
              <Kbb k="c" label="duplicate" />
              <Kbb k="x" label="delete" disabled={t.bundled} danger />
            </div>
          </div>
        </TPane>
      </div>

      <HintStrip
        items={[{k:"↑↓",label:"move"},{k:"↵",label:"use"},{k:"d",label:"default"},{k:"e",label:"edit"},{k:"c",label:"duplicate"},{k:"n",label:"new"},{k:"q",label:"back"}]}
      />
    </Terminal>
  );
}
function TemplateRow({ t, active, onClick }) {
  return (
    <div onClick={onClick} style={{
      display: "flex", alignItems: "center", gap: 12,
      padding: "7px 14px 7px 18px",
      background: active ? "var(--tui-selection)" : "transparent",
      borderLeft: `3px solid ${active ? "var(--tui-accent)" : "transparent"}`,
      cursor: "pointer",
    }}>
      <span style={{ width: 14, color: active ? "var(--tui-accent)" : "var(--tui-fg-deep)" }}>{active ? "›" : (t.bundled ? "▪" : "·")}</span>
      <span style={{ flex: 1, fontSize: 14 }}>{t.name}</span>
      {t.isDefault && <Pill kind="ok">[default]</Pill>}
      <span style={{ color: "var(--tui-fg-deep)", fontSize: 11 }}>{t.keys}</span>
    </div>
  );
}
function templatePreview(name) {
  const beastmode =
`# easy_creds default template — BEASTMODE
app:
  host: lighthouse.dev           # staging: lighthouse-staging.dev
  allowed_hosts: [localhost, .test]
  secret_key_base: <%= hex(64) %>

active_record_encryption:
  primary_key:          <%= hex(32) %>
  deterministic_key:    <%= hex(32) %>
  key_derivation_salt:  <%= hex(32) %>

cors:
  origins:
    - http://localhost:3000
    # staging:
    # - https://lighthouse-staging.dev

database:
  url: postgres://lighthouse@localhost:5432/lighthouse_dev

stripe:
  publishable_key: pk_test_…
  secret_key:      sk_test_…
  webhook_signing_secret: whsec_…`;
  const api =
`# rails-api — slim API template
secret_key_base: <%= hex(64) %>

active_record_encryption:
  primary_key:         <%= hex(32) %>
  deterministic_key:   <%= hex(32) %>
  key_derivation_salt: <%= hex(32) %>

database:
  url: postgres://api@localhost:5432/api_dev

jwt:
  signing_key: <%= hex(64) %>`;
  return name.includes("api") ? api : beastmode;
}
function Kbb({ k, label, accent, disabled, danger }) {
  const c = disabled ? "var(--tui-fg-deep)" : danger ? "var(--tui-err)" : accent ? "var(--tui-accent)" : "var(--tui-fg)";
  return (
    <span style={{
      display: "inline-flex", alignItems: "center", gap: 6,
      padding: "5px 10px", borderRadius: 6,
      border: `1px solid ${disabled ? "var(--tui-border)" : c}`,
      background: accent ? "color-mix(in srgb, var(--tui-accent) 12%, transparent)" : "var(--tui-pane-2)",
      color: c, fontSize: 12,
      opacity: disabled ? .5 : 1,
    }}>
      <Kbd accent={accent}>{k}</Kbd>{label}
    </span>
  );
}

// ═══════════════════════════════════════════════════════════════════
// SETTINGS
// ═══════════════════════════════════════════════════════════════════
function ScreenSettings({ theme = "midnight" }) {
  const opts = [
    { g: "Provider", items: [
      { label: "default vault",     value: "easy_creds",   hint: "1Password vault for credentials" },
      { label: "default template",  value: "default-beastmode", hint: "scaffolds new envs" },
      { label: "default provider",  value: "onepassword",  hint: "only onepassword for now" },
    ]},
    { g: "Editor", items: [
      { label: "editor",            value: "nvim",         hint: "overrides $EDITOR / $VISUAL" },
    ]},
    { g: "Paths", items: [
      { label: "global dir",        value: "~/.easy_creds",       mono: true },
      { label: "templates dir",     value: "~/.easy_creds/templates",  mono: true },
      { label: "registry",          value: "~/.easy_creds/projects.yml", mono: true },
      { label: "log",               value: "~/.easy_creds/log/easy_creds.log", mono: true, hint: "log_level: debug" },
    ]},
    { g: "Diagnostics", items: [
      { label: "test 1Password",    value: "amber@team.dev",  hint: "↵ to run op whoami", action: true },
      { label: "prune missing",     value: "1 entry stale",   hint: "remove dead registry rows", action: true, warn: true },
    ]},
  ];
  return (
    <Terminal theme={theme} title="easy_creds" subtitle="settings" label="settings">
      <TPrompt><span style={{ color: "var(--tui-fg)" }}>$ easy_creds settings</span></TPrompt>

      <div style={{ display: "flex", gap: 14, height: "calc(100% - 90px)" }}>
        <TPane title="global config" right="~/.easy_creds/config.yml" style={{ flex: 1.4 }}>
          <div>
            {opts.map((grp, gi) => (
              <React.Fragment key={gi}>
                <div style={{ padding: "12px 16px 4px", fontSize: 10, letterSpacing: ".22em", textTransform: "uppercase", color: "var(--tui-fg-deep)" }}>── {grp.g} ──</div>
                {grp.items.map((it, i) => (
                  <SettingRow key={it.label} {...it} active={gi === 0 && i === 0} />
                ))}
              </React.Fragment>
            ))}
          </div>
        </TPane>

        <TPane title="config preview" right="schema v2" accent style={{ flex: 1 }}>
          <pre style={{
            margin: 0, padding: 14,
            background: "var(--tui-bg-deep)",
            color: "var(--tui-fg-dim)",
            fontSize: 12, lineHeight: "18px", height: "100%",
            fontFamily: "var(--tui-font)",
            overflow: "auto",
          }}>{`schema_version: 2
global_dir:       ~/.easy_creds
default_vault:    easy_creds
default_provider: onepassword
default_template: default-beastmode
templates_dir:    ~/.easy_creds/templates
editor:           nvim
log_level:        debug
`}</pre>
        </TPane>
      </div>

      <HintStrip
        items={[{k:"↑↓",label:"move"},{k:"↵",label:"edit"},{k:"r",label:"reset"},{k:"s",label:"show paths"},{k:"q",label:"back"}]}
        right={<Pill kind="ok" glyph="✓">saved · 14:02:07</Pill>}
      />
    </Terminal>
  );
}
function SettingRow({ label, value, hint, mono, action, warn, active }) {
  return (
    <div style={{
      display: "flex", alignItems: "center", gap: 12,
      padding: "8px 16px 8px 18px",
      background: active ? "var(--tui-selection)" : "transparent",
      borderLeft: `3px solid ${active ? "var(--tui-accent)" : "transparent"}`,
    }}>
      <span style={{ width: 14, color: active ? "var(--tui-accent)" : "var(--tui-fg-deep)" }}>{active ? "›" : " "}</span>
      <div style={{ width: 170, color: "var(--tui-fg-dim)", fontSize: 13 }}>{label}</div>
      <div style={{ flex: 1, color: warn ? "var(--tui-warn)" : action ? "var(--tui-accent)" : "var(--tui-fg)", fontFamily: mono ? "var(--tui-font)" : undefined, fontSize: 13 }}>
        {value}
      </div>
      {hint && <span style={{ color: "var(--tui-fg-deep)", fontSize: 11 }}>{hint}</span>}
      {!action && <Kbd>↵</Kbd>}
    </div>
  );
}

Object.assign(window, { ScreenDiff, ScreenDoctor, ScreenTemplates, ScreenSettings });
