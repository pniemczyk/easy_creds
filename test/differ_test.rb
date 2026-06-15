# frozen_string_literal: true

require_relative 'test_helper'

class DifferTest < Minitest::Test
  def test_empty_when_identical
    local = { 'a' => '1' }
    changes = EasyCreds::Differ.compare(local: local, remote: local)
    assert_empty changes
  end

  def test_detects_added_key
    changes = EasyCreds::Differ.compare(local: {}, remote: { 'new_key' => 'v' })
    assert_equal 1, changes.size
    assert_equal :added, changes.first.kind
    assert_equal 'new_key', changes.first.key
  end

  def test_detects_removed_key
    changes = EasyCreds::Differ.compare(local: { 'gone' => 'v' }, remote: {})
    assert_equal 1, changes.size
    assert_equal :removed, changes.first.kind
  end

  def test_detects_modified_key
    changes = EasyCreds::Differ.compare(local: { 'k' => 'old' }, remote: { 'k' => 'new' })
    assert_equal 1, changes.size
    assert_equal :modified, changes.first.kind
  end

  def test_nested_hash_comparison
    local  = { 'db' => { 'host' => 'localhost' } }
    remote = { 'db' => { 'host' => 'prod-db' } }
    changes = EasyCreds::Differ.compare(local: local, remote: remote)
    assert_operator changes.size, :>, 0
    assert_equal :modified, changes.first.kind
  end
end
