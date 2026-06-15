# frozen_string_literal: true

require_relative '../../test_helper'
require 'ostruct'

class LocalInitTest < EasyCredsTestCase
  def setup
    @tmpdir = Dir.mktmpdir
    FileUtils.mkdir_p(File.join(@tmpdir, 'config/credentials'))
    File.write(File.join(@tmpdir, '.gitignore'), "# existing\n")
    @io = EasyCreds::CredentialsIO.new(@tmpdir)
  end

  def teardown
    FileUtils.remove_entry(@tmpdir)
  end

  def fake_prompt(answers = {})
    stub = Object.new
    stub.define_singleton_method(:yes?) { |_q, **| answers.fetch(:yes, false) }
    stub
  end

  def fake_op
    op = Object.new
    op.define_singleton_method(:item)                  { |_| nil }
    op.define_singleton_method(:read_credentials_key)  { |_, _| nil }
    op.define_singleton_method(:write_credentials_key) { |_, _, _| flunk 'op should not be called' }
    op
  end

  def ctx(prompt: fake_prompt, op: fake_op)
    EasyCreds::Context.new(
      env:    'development',
      config: OpenStruct.new(vault: 'fishme', credentials_item: 'credentials'),
      op:     op,
      io:     @io,
      theme:  EasyCreds::Theme,
      prompt: prompt,
      root:   @tmpdir
    )
  end

  def call(context = ctx)
    silence_io { EasyCreds::Actions::Local::Init.call(context) }
  end

  test "creates enc file and key" do
    call
    assert @io.enc_exists?('development', local: true)
    assert @io.key_exists?('development', local: true)
  end

  test "adds local gitignore rule" do
    call
    assert @io.gitignore_has_local_rule?
  end

  test "never calls op" do
    strict_op = Object.new
    %i[item read_credentials_key write_credentials_key].each do |m|
      strict_op.define_singleton_method(m) { |*| flunk "op.#{m} must not be called from Local::Init" }
    end
    call(ctx(op: strict_op))
  end

  test "aborts gracefully if enc already exists" do
    @io.ensure_key!('development', local: true)
    @io.write('development', { existing: true }, local: true)

    call
    result = @io.read('development', local: true)
    assert result[:existing]
  end
end
