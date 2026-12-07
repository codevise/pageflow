require 'spec_helper'

require 'support/helpers/rake_test_helper'
require 'support/helpers/suppress_output_test_helper'

RSpec.describe 'pageflow_scrolled:seeds:comments' do
  before do
    Rake::Task.define_task(:environment)
    Rake.application.rake_require 'tasks/pageflow_scrolled/seeds'
  end

  around do |example|
    suppress_output { example.run }
  end

  it 'sets up passed scenario' do
    rake 'pageflow_scrolled:seeds:comments', 'mixed_feed'

    expect(Pageflow::Entry.find_by!(title: 'Comments QA').draft.comment_threads.count).to eq(6)
  end
end
