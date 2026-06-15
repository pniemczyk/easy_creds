# frozen_string_literal: true

require_relative 'test_helper'
require 'active_support/core_ext/hash/keys'
require 'active_support/core_ext/hash/deep_merge'

class CredentialsIOTest < EasyCredsTestCase
  def setup
    @tmpdir = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@tmpdir, 'config/credentials'))
    @io = EasyCreds::CredentialsIO.new(@tmpdir)
  end

  def teardown
    FileUtils.remove_entry(@tmpdir)
  end

  # ── enc_path / key_path — local keyword ─────────────────────────────────────

  test "enc_exists? returns false for missing base file" do
    refute @io.enc_exists?('staging')
  end

  test "enc_exists? returns false for missing local file" do
    refute @io.enc_exists?('staging', local: true)
  end

  test "key_exists? returns false for missing base key" do
    refute @io.key_exists?('staging')
  end

  test "key_exists? returns false for missing local key" do
    refute @io.key_exists?('staging', local: true)
  end

  # ── write_key / key_exists? / key_value — base vs local ─────────────────────

  test "write_key creates base key file" do
    @io.write_key('staging', 'abc123')
    assert @io.key_exists?('staging')
    refute @io.key_exists?('staging', local: true)
    assert_equal 'abc123', @io.key_value('staging')
  end

  test "write_key with local true creates _local key file" do
    @io.write_key('staging', 'local_abc', local: true)
    assert @io.key_exists?('staging', local: true)
    refute @io.key_exists?('staging')
    assert_equal 'local_abc', @io.key_value('staging', local: true)
  end

  test "base and local key files are independent" do
    @io.write_key('staging', 'base_key')
    @io.write_key('staging', 'local_key', local: true)
    assert_equal 'base_key',  @io.key_value('staging')
    assert_equal 'local_key', @io.key_value('staging', local: true)
  end

  # ── ensure_key! ─────────────────────────────────────────────────────────────

  test "ensure_key! generates a key when none exists" do
    @io.ensure_key!('staging')
    assert @io.key_exists?('staging')
  end

  test "ensure_key! with local true generates a _local key" do
    @io.ensure_key!('staging', local: true)
    assert @io.key_exists?('staging', local: true)
    refute @io.key_exists?('staging')
  end

  # ── write / read — base vs local ────────────────────────────────────────────

  test "write and read round-trip base credentials" do
    @io.ensure_key!('staging')
    @io.write('staging', { databases: { primary: { host: 'base-host' } } })
    result = @io.read('staging')
    assert_equal 'base-host', result.dig(:databases, :primary, :host)
  end

  test "write and read round-trip local credentials independently" do
    @io.ensure_key!('staging', local: true)
    @io.write('staging', { databases: { primary: { host: 'local-host' } } }, local: true)
    result = @io.read('staging', local: true)
    assert_equal 'local-host', result.dig(:databases, :primary, :host)
  end

  test "local and base credential files are independent" do
    @io.ensure_key!('staging')
    @io.ensure_key!('staging', local: true)
    @io.write('staging', { secret: 'base_secret' })
    @io.write('staging', { secret: 'local_secret' }, local: true)
    assert_equal 'base_secret',  @io.read('staging')[:secret]
    assert_equal 'local_secret', @io.read('staging', local: true)[:secret]
  end

  # ── read_raw / write_raw — local keyword ────────────────────────────────────

  test "read_raw returns empty YAML when local file missing" do
    @io.ensure_key!('staging', local: true)
    assert_equal "--- {}\n", @io.read_raw('staging', local: true)
  end

  test "write_raw and read_raw round-trip local" do
    @io.ensure_key!('staging', local: true)
    yaml = "---\nfoo: bar\n"
    @io.write_raw('staging', yaml, local: true)
    assert_equal yaml, @io.read_raw('staging', local: true)
  end

  # ── gitignore helpers ───────────────────────────────────────────────────────

  test "gitignore_has_local_rule? returns false when .gitignore absent" do
    refute @io.gitignore_has_local_rule?
  end

  test "add_local_gitignore_rule! appends the rule" do
    File.write(File.join(@tmpdir, '.gitignore'), "# existing\n")
    @io.add_local_gitignore_rule!
    content = File.read(File.join(@tmpdir, '.gitignore'))
    assert_includes content, EasyCreds::CredentialsIO::LOCAL_GITIGNORE_RULE
    assert @io.gitignore_has_local_rule?
  end

  test "add_local_gitignore_rule! is idempotent" do
    File.write(File.join(@tmpdir, '.gitignore'), "# existing\n")
    @io.add_local_gitignore_rule!
    @io.add_local_gitignore_rule!
    count = File.read(File.join(@tmpdir, '.gitignore'))
               .scan(EasyCreds::CredentialsIO::LOCAL_GITIGNORE_RULE).size
    assert_equal 1, count
  end
end
