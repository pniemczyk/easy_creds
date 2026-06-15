# frozen_string_literal: true

require_relative '../../test_helper'
require 'ostruct'

class LocalSyncKeyTest < EasyCredsTestCase
  def setup
    @tmpdir = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@tmpdir, 'config/credentials'))
    @io = EasyCreds::CredentialsIO.new(@tmpdir)
  end

  def teardown
    FileUtils.remove_entry(@tmpdir)
  end

  # The gem's SyncKey action calls prompt.select(...) and expects the chosen
  # value (:push / :pull / :cancel) back.
  def fake_prompt(direction)
    stub = Object.new
    stub.define_singleton_method(:select) { |_q, _choices, **| direction }
    stub
  end

  def recording_op
    calls = []
    op = Object.new
    op.define_singleton_method(:calls) { calls }
    op.define_singleton_method(:read_credentials_key) do |field, _item|
      calls << [:read, field]
      'remote_key_value'
    end
    op.define_singleton_method(:write_credentials_key) do |field, value, _item|
      calls << [:write, field, value]
      true
    end
    op
  end

  def ctx(prompt:, op:)
    EasyCreds::Context.new(
      env:    'staging',
      config: OpenStruct.new(vault: 'fishme', credentials_item: 'credentials'),
      op:     op,
      io:     @io,
      theme:  EasyCreds::Theme,
      prompt: prompt,
      root:   @tmpdir
    )
  end

  def call(prompt:, op:)
    silence_io { EasyCreds::Actions::Local::SyncKey.call(ctx(prompt: prompt, op: op)) }
  end

  test "push sends <env>_local field to 1Password" do
    @io.write_key('staging', 'my_local_key', local: true)
    op = recording_op

    call(prompt: fake_prompt(:push), op: op)

    assert_equal 1, op.calls.size
    assert_equal :write,          op.calls.first[0]
    assert_equal 'staging_local', op.calls.first[1]
    assert_equal 'my_local_key',  op.calls.first[2]
  end

  test "pull writes key from 1Password to local key file" do
    op = recording_op

    call(prompt: fake_prompt(:pull), op: op)

    assert_equal 1, op.calls.size
    assert_equal :read,           op.calls.first[0]
    assert_equal 'staging_local', op.calls.first[1]
    assert @io.key_exists?('staging', local: true)
    assert_equal 'remote_key_value', @io.key_value('staging', local: true)
  end

  test "cancel does not call op" do
    op = recording_op
    call(prompt: fake_prompt(:cancel), op: op)
    assert_empty op.calls
  end

  test "push does not touch yml.enc file" do
    @io.write_key('staging', 'my_local_key', local: true)
    op = recording_op
    enc_path = File.join(@tmpdir, 'config/credentials/staging_local.yml.enc')

    call(prompt: fake_prompt(:push), op: op)

    refute File.exist?(enc_path)
  end
end
