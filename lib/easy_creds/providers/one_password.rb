# frozen_string_literal: true

require 'json'
require 'logger' # stdlib
require 'pathname'
require 'tempfile'

module EasyCreds
  module Providers
    class OnePassword < Base
      Result = Data.define(:ok, :stdout, :stderr)

      attr_reader :vault

      def initialize(vault:, runner: nil, log_dir: nil, **)
        super()
        @vault  = vault
        @runner = runner || method(:shell_run)
        @logger = build_logger(log_dir)
      end

      def signed_in?
        result = run('op', 'whoami', '--format=json')
        return false unless result.ok

        data = JSON.parse(result.stdout)
        data.key?('account_uuid') || data.key?('email')
      rescue JSON::ParserError
        false
      end

      def account_email
        result = run('op', 'whoami', '--format=json')
        return nil unless result.ok

        JSON.parse(result.stdout)['email']
      rescue JSON::ParserError
        nil
      end

      def vault_exists?
        result = run('op', 'vault', 'list', '--format=json')
        return false unless result.ok

        vaults = JSON.parse(result.stdout)
        vaults.any? { |v| v['name'] == @vault }
      rescue JSON::ParserError
        false
      end

      def create_vault(name)
        run('op', 'vault', 'create', name).ok
      end

      def item(env)
        result = run('op', 'item', 'get', env_item(env), "--vault=#{@vault}", '--format=json')
        return nil unless result.ok

        fields_from_json(result.stdout)
      rescue JSON::ParserError
        nil
      end

      def item_exists?(env)
        run('op', 'item', 'get', env_item(env), "--vault=#{@vault}", '--format=json').ok
      end

      def create_item(env, fields)
        with_template_file(build_template(env_item(env), fields)) do |path|
          run('op', 'item', 'create', "--vault=#{@vault}", "--template=#{path}")
        end.ok
      end

      def update_item(env, all_fields)
        update_named_item(env_item(env), all_fields)
      end

      def read_credentials_key(env, credentials_item)
        result = run('op', 'read', "op://#{@vault}/#{credentials_item}/#{env}")
        result.ok ? result.stdout.strip : nil
      end

      def write_credentials_key(env, key_value, credentials_item)
        existing = run('op', 'item', 'get', credentials_item, "--vault=#{@vault}", '--format=json')

        if existing.ok
          all_fields = fields_from_json(existing.stdout).merge(env => key_value)
          update_named_item(credentials_item, all_fields)
        else
          with_template_file(build_template(credentials_item, { env => key_value })) do |path|
            run('op', 'item', 'create', "--vault=#{@vault}", "--template=#{path}")
          end.ok
        end
      rescue JSON::ParserError => e
        log(:error, "JSON parse error in write_credentials_key: #{e.message}")
        false
      end

      private

      def env_item(env) = env.to_s

      def run(*cmd)
        @runner.call(*cmd)
      end

      def shell_run(*cmd)
        log(:debug, "$ #{cmd.join(' ')}")
        stdout_r, stdout_w = IO.pipe
        stderr_r, stderr_w = IO.pipe
        pid = spawn(*cmd, out: stdout_w, err: stderr_w)
        stdout_w.close
        stderr_w.close
        stdout_str = stdout_r.read
        stderr_str = stderr_r.read
        stdout_r.close
        stderr_r.close
        _, status = Process.wait2(pid)
        log_shell_result(status, stdout_str, stderr_str)
        Result.new(ok: status.success?, stdout: stdout_str, stderr: stderr_str)
      end

      def log_shell_result(status, stdout_str, stderr_str)
        if status.success?
          log(:debug, '  exit 0')
        else
          log(:error, "  exit #{status.exitstatus}")
          log(:error, "  stderr: #{stderr_str.strip}") unless stderr_str.strip.empty?
          log(:error, "  stdout: #{stdout_str[0, 500].strip}") unless stdout_str.strip.empty?
        end
      end

      def update_named_item(name, all_fields)
        log(:debug, "update_named_item: deleting '#{name}' then recreating")
        del = run('op', 'item', 'delete', name, "--vault=#{@vault}")
        log(:warn, "delete '#{name}' failed: #{del.stderr.strip}") unless del.ok
        with_template_file(build_template(name, all_fields)) do |path|
          run('op', 'item', 'create', "--vault=#{@vault}", "--template=#{path}")
        end.ok
      end

      def fields_from_json(json_str)
        data   = JSON.parse(json_str)
        fields = data['fields'] || []
        fields.each_with_object({}) do |field, acc|
          label = field['label']
          value = field['value']
          acc[label] = value if label.present?
        end
      end

      def build_template(title, fields)
        {
          'title' => title,
          'category' => 'SECURE_NOTE',
          'fields' => fields.map do |label, value|
            { 'label' => label.to_s, 'type' => 'CONCEALED', 'value' => value.to_s }
          end
        }
      end

      def with_template_file(template)
        Tempfile.create(['op_template', '.json']) do |f|
          f.write(template.to_json)
          f.flush
          File.chmod(0o600, f.path)
          yield f.path
        end
      end

      def build_logger(log_dir)
        return nil unless log_dir

        dir = Pathname.new(log_dir)
        dir.mkpath
        l = ::Logger.new(dir.join('easy_creds.log'), 'daily')
        l.level = ::Logger::DEBUG
        l.formatter = proc { |sev, time, _, msg| "[#{time.strftime('%F %T')}] #{sev}: #{msg}\n" }
        l
      end

      def log(level, msg)
        @logger&.public_send(level, msg)
      end
    end
  end
end
