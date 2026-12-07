namespace :pageflow_scrolled do
  namespace :seeds do
    desc 'Set up a comment scenario for QA. Prompts for a scenario if none is ' \
         'passed. Reads ENTRY, VIEWER, OTHER, AT and KEEP from the environment, ' \
         'see PageflowScrolled::Seeds::CommentScenariosTask.'
    task :comments, [:scenario] => :environment do |_task, args|
      PageflowScrolled::Seeds::CommentScenariosTask.new.run(args[:scenario])
    end
  end
end
