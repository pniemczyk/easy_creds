# frozen_string_literal: true

require_relative '../../test_helper'
require 'ostruct'

class LocalDeleteTest < EasyCredsTestCase
  def setup
    @tmpdir = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@tmpdir, 'config/credentials'))
    @io = EasyCreds::CredentialsIO.new(@tmpdir)
  end

  def teardown
    FileUtils.remove_entry(@tmpdir)
  end

  def fake_prompt(confirm)
    stub = Object.new
    stub.define_singleton_method(:yes?) { |_q, **| confirm }
    stub
  end

  def ctx(prompt:)
    EasyCreds::Context.new(
      env:    'development',
      config: OpenStruct.new(vault: 'fishme', credentials_item: 'credentials'),
      op:     Object.new,
      io:     @io,
      theme:  EasyCreds::Theme,
      prompt: prompt,
      root:   @tmpdir
    )
  end

  def call(prompt)
    silence_io { EasyCreds::Actions::Local::Delete.call(ctx(prompt: prompt)) }
  end

  test "deletes both files when confirmed" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { secret: 'val' }, local: true)
    assert @io.enc_exists?('development', local: true)
    assert @io.key_exists?('development', local: true)

    call(fake_prompt(true))

    refute @io.enc_exists?('development', local: true)
    refute @io.key_exists?('development', local: true)
  end

  test "does not delete when user cancels" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { secret: 'val' }, local: true)

    call(fake_prompt(false))

    assert @io.enc_exists?('development', local: true)
    assert @io.key_exists?('development', local: true)
  end

  test "is no-op when no files exist" do
    # Must not raise and must not delete anything that isn't there.
    call(fake_prompt(true))
    refute @io.enc_exists?('development', local: true)
    refute @io.key_exists?('development', local: true)
  end
end
