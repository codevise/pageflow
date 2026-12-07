require 'thor'

module PageflowScrolled
  module Seeds
    # Backs `rake pageflow_scrolled:seeds:comments`. Sets up a QA
    # entry and users via the seed helpers and runs a
    # {CommentScenarios} scenario, prompting for one if none is
    # passed.
    #
    # Reads the following environment variables:
    #
    # - `ENTRY`: id or title of the entry. Defaults to a seeded
    #   "Comments QA" entry.
    # - `VIEWER`: email of the user the activity is set up for.
    #   Defaults to `admin@example.com`.
    # - `OTHER`: email of the user the activity comes from.
    #   Defaults to `reviewer@example.com`.
    # - `AT`: time of the latest activity, either parseable or like
    #   `2.days.ago`. Defaults to now.
    # - `KEEP`: set to keep existing threads of the entry.
    #
    # @api private
    class CommentScenariosTask
      include Pageflow::Seeds
      include PageflowScrolled::Seeds

      QA_ENTRY_TITLE = 'Comments QA'.freeze
      DEFAULT_VIEWER = 'admin@example.com'.freeze
      DEFAULT_OTHER = 'reviewer@example.com'.freeze

      def initialize(env: ENV, shell: Thor::Shell::Color.new)
        @env = env
        @shell = shell
      end

      def run(scenario_name = nil)
        entry = find_or_create_entry
        viewer = find_or_create_user(@env.fetch('VIEWER', DEFAULT_VIEWER), entry)
        other = find_or_create_user(@env.fetch('OTHER', DEFAULT_OTHER), entry,
                                    first_name: 'Rita', last_name: 'Reviewer')

        scenarios = CommentScenarios.new(entry:, viewer:, other:, at: parse_time(@env['AT']))
        scenario = CommentScenarios.find(scenario_name || choose_scenario(scenarios))

        scenarios.clear unless @env['KEEP']
        scenarios.run(scenario.name)

        @shell.say("Set up '#{scenario.name}' on entry '#{entry.title}' (id #{entry.id}) " \
                   "for #{viewer.email}.")
      end

      private

      def find_or_create_entry
        if @env['ENTRY'].present?
          Pageflow::Entry.find_by(id: @env['ENTRY']) ||
            Pageflow::Entry.find_by!(title: @env['ENTRY'])
        else
          sample_scrolled_entry(attributes: qa_entry_attributes)
        end
      end

      def find_or_create_user(email, entry, **attributes)
        user(email:, **attributes).tap do |user|
          next if user.admin? || Pageflow::Membership.exists?(entity: entry, user:)

          membership(user:, entity: entry, role: :previewer)
        end
      end

      def choose_scenario(scenarios)
        rows = CommentScenarios.all.map.with_index(1) do |scenario, index|
          [index.to_s, scenario.name.to_s, scenario.description]
        end

        print_scenarios(scenarios, rows)

        loop do
          answer = @shell.ask('Scenario:')
          raise ArgumentError, 'No scenario chosen' if answer.nil?

          row = rows.find { |candidate| candidate.first(2).include?(answer) }

          return row[1] if row

          @shell.say("Enter a number or name from the list.\n")
        end
      end

      def print_scenarios(scenarios, rows)
        @shell.say("Comment scenarios for entry '#{scenarios.entry.title}' " \
                   "(viewer #{scenarios.viewer.email}, other #{scenarios.other.email}):\n\n")
        @shell.print_table(rows, indent: 2)
        @shell.say("\n")
      end

      def parse_time(value)
        return Time.current if value.blank?

        if (match = value.match(/\A(\d+)\.(minutes?|hours?|days?|weeks?)\.ago\z/))
          match[1].to_i.public_send(match[2]).ago
        else
          Time.zone.parse(value) || raise(ArgumentError, "Cannot parse AT=#{value}")
        end
      end

      def qa_entry_attributes
        {
          account: account(name: 'Pageflow'),
          title: QA_ENTRY_TITLE,
          features_configuration: {'scrolled_entry_type' => true, 'commenting' => true},
          chapters: [{'sections' => [qa_section, qa_section]}]
        }
      end

      def qa_section
        {
          'transition' => 'scroll',
          'foreground' => [
            text_block('Comment threads attach to the images of this section.'),
            inline_image,
            text_block('Text between images.'),
            inline_image,
            text_block('Text after images.')
          ]
        }
      end

      def inline_image
        {'type' => 'inlineImage', 'props' => {}}
      end

      def text_block(text)
        {
          'type' => 'textBlock',
          'props' => {
            'value' => [{'type' => 'paragraph', 'children' => [{'text' => text}]}]
          }
        }
      end
    end
  end
end
