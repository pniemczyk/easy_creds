# frozen_string_literal: true

require_relative '../test_helper'

class InitDispatchTest < Minitest::Test
  D = EasyCreds::Views::InitDispatch

  def build_state
    entries = [
      EasyCreds::Entry.new(key: 'secret_key_base', placeholder: nil, hint: :secret_key_base),
      EasyCreds::Entry.new(key: 'active_record_encryption.primary_key', placeholder: nil, hint: :ar_encryption),
      EasyCreds::Entry.new(key: 'active_record_encryption.deterministic_key', placeholder: nil, hint: :ar_encryption),
      EasyCreds::Entry.new(key: 'active_record_encryption.key_derivation_salt', placeholder: nil, hint: :ar_encryption)
    ]
    EasyCreds::InitState.new(entries: entries)
  end

  def test_navigation_keys_move_cursor
    state = build_state
    assert_nil D.handle("\e[B", state, root: '/tmp')
    assert_equal 1, state.cursor
    assert_nil D.handle("\e[A", state, root: '/tmp')
    assert_equal 0, state.cursor
  end

  def test_generate_threads_root_into_default_for
    state = build_state
    captured = {}
    EasyCreds::Generators.stub(:default_for, lambda { |hint, root:|
      captured[:hint] = hint
      captured[:root] = root
      'generated-value'
    }) do
      D.handle('g', state, root: '/my/rails/root')
    end
    assert_equal :secret_key_base, captured[:hint]
    assert_equal '/my/rails/root', captured[:root]
    assert_equal 'generated-value', state.entries.first.value
  end

  def test_ar_batch_threads_root_into_ar_encryption_keys
    state = build_state
    captured = {}
    keys = {
      'active_record_encryption.primary_key' => 'p',
      'active_record_encryption.deterministic_key' => 'd',
      'active_record_encryption.key_derivation_salt' => 's'
    }
    EasyCreds::Generators.stub(:ar_encryption_keys, lambda { |root|
      captured[:root] = root
      keys
    }) do
      D.handle('b', state, root: '/my/rails/root')
    end
    assert_equal '/my/rails/root', captured[:root]
    assert_equal 'p', state.entries[1].value
  end

  def test_signal_keys_pass_through
    state = build_state
    assert_equal :save, D.handle('s', state, root: '/tmp')
    assert_equal :quit, D.handle('q', state, root: '/tmp')
    assert_equal :manual_entry, D.handle('m', state, root: '/tmp')
  end
end
