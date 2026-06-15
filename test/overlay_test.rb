# frozen_string_literal: true

require_relative 'test_helper'
require 'active_support/core_ext/hash/keys'
require 'active_support/core_ext/hash/deep_merge'
require 'active_support/ordered_options'

# Locks the dual call signature of EasyCreds::Overlay.apply!:
#   - apply!(rails_application)        — the form the installer-generated initializer uses
#   - apply!(creds, root, env)         — the explicit triple
class OverlayTest < EasyCredsTestCase
  def setup
    @tmpdir = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@tmpdir, 'config/credentials'))
    @io = EasyCreds::CredentialsIO.new(@tmpdir)
  end

  def teardown
    FileUtils.remove_entry(@tmpdir)
  end

  # Stand-in for Rails.application.credentials (responds like OrderedOptions).
  def fake_creds(initial = {})
    opts = ActiveSupport::OrderedOptions.new
    initial.each { |k, v| opts[k] = v }
    opts
  end

  # Stand-in for Rails.application — exposes credentials/root/env.
  def fake_app(creds, env = 'development')
    app = Object.new
    app.define_singleton_method(:credentials) { creds }
    app.define_singleton_method(:root)        { Pathname.new(@root) }
    app.define_singleton_method(:env)         { env }
    app.instance_variable_set(:@root, @tmpdir)
    app
  end

  # ── triple form: apply!(creds, root, env) ───────────────────────────────────

  test "triple form is no-op when local file absent" do
    creds = fake_creds(secret_key_base: 'original')
    EasyCreds::Overlay.apply!(creds, @tmpdir, 'development')
    assert_equal 'original', creds[:secret_key_base]
  end

  test "triple form is no-op when key absent but enc present" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { secret_key_base: 'override' }, local: true)
    FileUtils.rm(File.join(@tmpdir, 'config/credentials/development_local.key'))

    creds = fake_creds(secret_key_base: 'original')
    EasyCreds::Overlay.apply!(creds, @tmpdir, 'development')
    assert_equal 'original', creds[:secret_key_base]
  end

  test "triple form replaces top-level scalar" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { secret_key_base: 'overridden' }, local: true)

    creds = fake_creds(secret_key_base: 'original')
    EasyCreds::Overlay.apply!(creds, @tmpdir, 'development')
    assert_equal 'overridden', creds[:secret_key_base]
  end

  test "triple form deep-merges nested hash, preserving untouched keys" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { databases: { primary: { password: 'override_pw' } } }, local: true)

    existing_db = ActiveSupport::OrderedOptions.new
    existing_db[:host]     = 'original-host'
    existing_db[:password] = 'original-pw'
    existing_primary = ActiveSupport::OrderedOptions.new
    existing_primary[:primary] = existing_db
    creds = fake_creds(databases: existing_primary)

    EasyCreds::Overlay.apply!(creds, @tmpdir, 'development')

    merged = creds[:databases]
    assert_equal 'override_pw',   merged[:primary][:password]
    assert_equal 'original-host', merged[:primary][:host]
    assert_instance_of ActiveSupport::OrderedOptions, merged
    assert_instance_of ActiveSupport::OrderedOptions, merged[:primary]
    assert_equal 'override_pw',   creds.databases.primary.password
    assert_equal 'original-host', creds.databases.primary.host
  end

  test "triple form returns OrderedOptions for a fresh nested key" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { new_service: { api_key: 'abc123', region: 'eu' } }, local: true)

    creds = fake_creds
    EasyCreds::Overlay.apply!(creds, @tmpdir, 'development')

    assert_instance_of ActiveSupport::OrderedOptions, creds[:new_service]
    assert_equal 'abc123', creds.new_service.api_key
    assert_equal 'eu',     creds.new_service.region
  end

  test "triple form does not raise when enc file is corrupted" do
    @io.ensure_key!('development', local: true)
    enc_path = File.join(@tmpdir, 'config/credentials/development_local.yml.enc')
    File.write(enc_path, 'not-valid-encrypted-content')

    creds = fake_creds(secret_key_base: 'original')
    # Must not raise even though the file is corrupted (Minitest fails on raise).
    capture_io { EasyCreds::Overlay.apply!(creds, @tmpdir, 'development') }
    assert_equal 'original', creds[:secret_key_base]
  end

  # ── application form: apply!(rails_application) ──────────────────────────────

  test "application form is no-op when local file absent" do
    creds = fake_creds(secret_key_base: 'original')
    EasyCreds::Overlay.apply!(fake_app(creds))
    assert_equal 'original', creds[:secret_key_base]
  end

  test "application form replaces top-level scalar" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { secret_key_base: 'overridden' }, local: true)

    creds = fake_creds(secret_key_base: 'original')
    EasyCreds::Overlay.apply!(fake_app(creds))
    assert_equal 'overridden', creds[:secret_key_base]
  end

  test "application form deep-merges nested hash from the app's env" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { databases: { primary: { password: 'override_pw' } } }, local: true)

    existing_db = ActiveSupport::OrderedOptions.new
    existing_db[:host]     = 'original-host'
    existing_db[:password] = 'original-pw'
    existing_primary = ActiveSupport::OrderedOptions.new
    existing_primary[:primary] = existing_db
    creds = fake_creds(databases: existing_primary)

    EasyCreds::Overlay.apply!(fake_app(creds))

    assert_equal 'override_pw',   creds.databases.primary.password
    assert_equal 'original-host', creds.databases.primary.host
  end
end
