# frozen_string_literal: true

module EasyCreds
  module Actions
    module Local
      def self.call(ctx)
        loop do
          Views::Header.render(ctx)
          action = Views::LocalMenu.ask(ctx.prompt, ctx.env)

          case action
          when :status      then Local::Status.call(ctx)
          when :init        then Local::Init.call(ctx)
          when :edit        then Local::Edit.call(ctx)
          when :editor_edit then Local::EditorEdit.call(ctx)
          when :sync_key    then Local::SyncKey.call(ctx)
          when :delete      then Local::Delete.call(ctx)
          when :back        then break
          end

          next if action == :back

          puts ''
          ctx.prompt.keypress("  #{Theme.dim('Press any key to continue...')}", keys: %i[return space])
        rescue TTY::Reader::InputInterrupt
          break
        end
      end
    end
  end
end
