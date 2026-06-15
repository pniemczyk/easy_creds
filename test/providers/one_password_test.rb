# frozen_string_literal: true

require_relative '../test_helper'
require 'json'

class OnePasswordTest < EasyCredsTestCase
  Result = EasyCreds::Providers::OnePassword::Result

  # Fake runner that records calls and returns canned responses.
  class FakeRunner
    attr_reader :calls

    def initialize(responses = {})
      @responses = responses
      @calls     = []
    end

    def call(*cmd)
      @calls << cmd
      key = cmd.join(' ')
      @responses.each do |pattern, result|
        return result if key.include?(pattern)
      end
      Result.new(ok: false, stdout: '', stderr: "no match for: #{key}")
    end
  end

  def client(responses = {})
    runner = FakeRunner.new(responses)
    op     = EasyCreds::Providers::OnePassword.new(vault: 'fishme', runner: runner.method(:call))
    [op, runner]
  end

  # ── signed_in? ──────────────────────────────────────────────────────────────

  test "signed_in? returns true when whoami succeeds with account_uuid" do
    json = { 'account_uuid' => 'abc123', 'email' => 'user@example.com' }.to_json
    op, runner = client('op whoami' => Result.new(ok: true, stdout: json, stderr: ''))
    assert_predicate op, :signed_in?
    assert runner.calls.any? { |c| c.include?('whoami') }
  end

  test "signed_in? returns false on non-zero exit" do
    op, _runner = client('op whoami' => Result.new(ok: false, stdout: '', stderr: 'not signed in'))
    refute_predicate op, :signed_in?
  end

  test "signed_in? returns false on JSON parse error" do
    op, _runner = client('op whoami' => Result.new(ok: true, stdout: 'not json', stderr: ''))
    refute_predicate op, :signed_in?
  end

  # ── vault_exists? ─────────────────────────────────────────────────────────────

  test "vault_exists? returns true when vault name is present" do
    json = [{ 'id' => 'v1', 'name' => 'fishme' }, { 'id' => 'v2', 'name' => 'other' }].to_json
    op, _runner = client('op vault list' => Result.new(ok: true, stdout: json, stderr: ''))
    assert_predicate op, :vault_exists?
  end

  test "vault_exists? returns false when vault not found" do
    json = [{ 'id' => 'v2', 'name' => 'other' }].to_json
    op, _runner = client('op vault list' => Result.new(ok: true, stdout: json, stderr: ''))
    refute_predicate op, :vault_exists?
  end

  # ── item ──────────────────────────────────────────────────────────────────────

  test "item parses fields from op item get JSON" do
    json = {
      'fields' => [
        { 'label' => 'devise_secret_key', 'type' => 'CONCEALED', 'value' => 'secret' },
        { 'label' => 'openai.api_key',    'type' => 'CONCEALED', 'value' => 'key123' }
      ]
    }.to_json
    op, _runner = client('op item get' => Result.new(ok: true, stdout: json, stderr: ''))
    fields = op.item('staging')
    assert_equal 'secret', fields['devise_secret_key']
    assert_equal 'key123', fields['openai.api_key']
  end

  test "item returns nil when item not found" do
    op, _runner = client('op item get' => Result.new(ok: false, stdout: '', stderr: '[ERROR] not found'))
    assert_nil op.item('staging')
  end

  test "item returns nil on JSON parse error" do
    op, _runner = client('op item get' => Result.new(ok: true, stdout: 'bad json', stderr: ''))
    assert_nil op.item('staging')
  end

  # ── create_vault ──────────────────────────────────────────────────────────────

  test "create_vault returns true on success" do
    op, runner = client('op vault create' => Result.new(ok: true, stdout: '', stderr: ''))
    assert op.create_vault('fishme')
    assert runner.calls.any? { |c| c.include?('vault') && c.include?('create') }
  end

  # ── item_exists? ──────────────────────────────────────────────────────────────

  test "item_exists? returns true when item get succeeds" do
    json = { 'fields' => [] }.to_json
    op, _runner = client('op item get' => Result.new(ok: true, stdout: json, stderr: ''))
    assert op.item_exists?('staging')
  end

  test "item_exists? returns false on failure" do
    op, _runner = client('op item get' => Result.new(ok: false, stdout: '', stderr: 'not found'))
    refute op.item_exists?('staging')
  end

  # ── read_credentials_key ──────────────────────────────────────────────────────

  test "read_credentials_key returns the stripped value" do
    op, runner = client('op read' => Result.new(ok: true, stdout: "deadbeef\n", stderr: ''))
    assert_equal 'deadbeef', op.read_credentials_key('staging', 'credentials')
    assert runner.calls.any? { |c| c.include?('op://fishme/credentials/staging') }
  end

  test "read_credentials_key returns nil on failure" do
    op, _runner = client('op read' => Result.new(ok: false, stdout: '', stderr: 'not found'))
    assert_nil op.read_credentials_key('staging', 'credentials')
  end
end
