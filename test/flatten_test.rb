# frozen_string_literal: true

require_relative 'test_helper'

class FlattenTest < Minitest::Test
  def test_dot_flattens_nested_hash
    result = EasyCreds::Flatten.dot({ 'a' => { 'b' => 'v' } })
    assert_equal({ 'a.b' => 'v' }, result)
  end

  def test_dot_leaves_flat_hash_unchanged
    result = EasyCreds::Flatten.dot({ 'key' => 'value' })
    assert_equal({ 'key' => 'value' }, result)
  end

  def test_unflatten_rebuilds_nested_hash_with_symbol_keys
    result = EasyCreds::Flatten.unflatten({ 'a.b' => 'v' })
    assert_equal({ a: { b: 'v' } }, result)
  end

  def test_round_trip_preserves_values
    original = { 'x' => { 'y' => { 'z' => '42' } } }
    flat     = EasyCreds::Flatten.dot(original)
    restored = EasyCreds::Flatten.unflatten(flat)
    assert_equal '42', restored.dig(:x, :y, :z)
  end

  def test_dot_handles_empty_hash
    assert_equal({}, EasyCreds::Flatten.dot({}))
  end
end
