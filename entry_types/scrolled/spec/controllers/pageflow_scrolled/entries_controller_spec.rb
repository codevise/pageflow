require 'spec_helper'

require 'pageflow/entries_controller_test_helper'
require 'pageflow/test_widget_type'

require 'pageflow/matchers/have_meta_tag'
require 'pageflow/matchers/have_json_ld'

module PageflowScrolled
  RSpec.describe EntriesController, type: :controller do
    include Pageflow::EntriesControllerTestHelper

    render_views

    describe '#show' do
      it 'renders script tag for frontend js' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('script[src*=pageflow-scrolled-frontend]',
                                               visible: false)
      end

      it 'server side renders entry' do
        entry = create(:entry, :published, type_name: 'scrolled')
        chapter = create(:scrolled_chapter, revision: entry.published_revision)
        section = create(:section, chapter:)
        create(:content_element,
               section:,
               position: 4,
               type_name: 'inlineImage',
               configuration: {caption: 'Some caption'})

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('figcaption', text: 'Some caption')
      end

      it 'renders seed only once for server side rendering and seed script tag' do
        entry = create(:entry, :published, type_name: 'scrolled')
        seed_renders = []
        callback = lambda do |*, payload|
          seed_renders << payload[:identifier] if payload[:identifier]
                                                  .end_with?('entry_json_seed/_entry.json.jbuilder')
        end

        ActiveSupport::Notifications.subscribed(callback, 'render_partial.action_view') do
          get_with_entry_env(:show, entry:)
        end

        expect(seed_renders.size).to eq(1)
      end

      it 'server side renders external links with target top in embed mode' do
        entry = create(:entry, :published, type_name: 'scrolled')
        chapter = create(:scrolled_chapter, revision: entry.published_revision)
        section = create(:section, chapter:)
        create(:content_element,
               section:,
               type_name: 'textBlock',
               configuration: {
                 value: [{
                   type: 'paragraph',
                   children: [
                     {
                       type: 'link',
                       href: 'https://example.com',
                       children: [{text: 'External link'}]
                     }
                   ]
                 }]
               })

        get_with_entry_env(:show, entry:, embed: true)

        expect(response.body).to have_selector('a[href="https://example.com"][target="_top"]')
      end

      it 'renders widget head fragments' do
        widget_type = Pageflow::TestWidgetType
                      .new(name: 'test_widget',
                           rendered_head_fragment: '<meta name="some_test" content="value">')

        pageflow_configure do |config|
          config.widget_types.register(widget_type)
        end

        entry = create(:entry, :published, type_name: 'scrolled')
        create(:widget, subject: entry.published_revision, type_name: 'test_widget')

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_meta_tag.with_name('some_test')
      end

      it 'renders widgets at bottom of entry' do
        widget_type = Pageflow::TestWidgetType.new(name: 'test_widget',
                                                   rendered: '<div class="test_widget"></div>')

        pageflow_configure do |config|
          config.widget_types.register(widget_type)
        end

        entry = create(:entry, :published, type_name: 'scrolled')
        create(:widget, subject: entry.published_revision, type_name: 'test_widget')

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('div.test_widget')
      end

      it 'lets widget types opt out if being rendered in preview' do
        widget_type = Pageflow::TestWidgetType
                      .new(name: 'test_widget',
                           enabled_in_preview: false,
                           rendered_head_fragment: '<meta name="some_test" content="value">',
                           rendered: '<div class="test_widget"></div>')

        pageflow_configure do |config|
          config.widget_types.register(widget_type)
        end

        entry = create(:entry, :published, type_name: 'scrolled')
        create(:widget, subject: entry.draft, type_name: 'test_widget')

        get_with_entry_env(:show, entry:, mode: :preview)

        expect(response.body).not_to have_selector('div.test_widget')
        expect(response.body).not_to have_meta_tag.with_name('some_test')
      end

      it 'uses locale of entry' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       published_revision_attributes: {locale: 'de'})

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('html[lang=de]')
      end

      it 'renders entry locale in seed data' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       published_revision_attributes: {locale: 'de'})

        get_with_entry_env(:show, entry:, ui_locale: :en)

        expect(scrolled_seed['i18n']['locale']).to eq('de')
      end

      it 'renders ui locale in seed data in preview mode' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       draft_attributes: {locale: 'de'})

        get_with_entry_env(:show, entry:, mode: :preview, ui_locale: :en)

        expect(scrolled_seed['i18n']['locale']).to eq('en')
      end

      it 'still uses entry locale as document language in preview mode' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       draft_attributes: {locale: 'de'})

        get_with_entry_env(:show, entry:, mode: :preview, ui_locale: :en)

        expect(response.body).to have_selector('html[lang=de]')
      end

      it 'uses ltr text direction for de entry loclae' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       published_revision_attributes: {locale: 'de'})

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('html[dir=ltr]')
      end

      it 'uses rtl text direction for ar entry loclae' do
        entry = create(:entry,
                       :published,
                       type_name: 'scrolled',
                       published_revision_attributes: {locale: 'ar'})

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('html[dir=rtl]')
      end

      it 'renders structured data' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_json_ld('@type' => 'Article')
      end

      it 'renders feed link' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).to have_selector('link[type="application/atom+xml"]',
                                               visible: false)
      end

      it 'includes embed false in seed data by default' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).to include('"embed":false')
      end

      it 'includes embed true in seed data for embed requests' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:, embed: true)

        expect(response.body).to include('"embed":true')
      end

      it 'includes origin_url in seed data' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).to include('"originUrl":"http://test.host/test/entry"')
      end

      it 'includes loadCommenting flag in preview mode when feature is enabled' do
        entry = create(:entry, :published, type_name: 'scrolled',
                                           with_feature: 'commenting')

        get_with_entry_env(:show, entry:, mode: :preview)

        expect(response.body).to include('"loadCommenting":true')
      end

      it 'does not include loadCommenting flag in preview mode when feature is disabled' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:, mode: :preview)

        expect(response.body).not_to include('"loadCommenting"')
      end

      it 'does not include loadCommenting flag in published mode' do
        entry = create(:entry, :published, type_name: 'scrolled',
                                           with_feature: 'commenting')

        get_with_entry_env(:show, entry:)

        expect(response.body).not_to include('"loadCommenting"')
      end

      it 'does not include inline editing stylesheet pack' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:)

        expect(response.body).not_to have_selector(
          'link[href*="pageflow-scrolled-frontend-inlineEditing"]',
          visible: false
        )
      end

      it 'includes commenting stylesheet pack in preview mode when feature is enabled' do
        entry = create(:entry, :published, type_name: 'scrolled',
                                           with_feature: 'commenting')

        get_with_entry_env(:show, entry:, mode: :preview)

        expect(response.body).to have_selector(
          'link[href*="pageflow-scrolled-frontend-commenting"]',
          visible: false
        )
      end

      it 'does not include commenting stylesheet pack when feature is disabled' do
        entry = create(:entry, :published, type_name: 'scrolled')

        get_with_entry_env(:show, entry:, mode: :preview)

        expect(response.body).not_to have_selector(
          'link[href*="pageflow-scrolled-frontend-commenting"]',
          visible: false
        )
      end

      it 'renders csrf meta tags when commenting is enabled' do
        entry = create(:entry, :published, type_name: 'scrolled',
                                           with_feature: 'commenting')

        with_forgery_protection do
          get_with_entry_env(:show, entry:, mode: :preview)
        end

        expect(response.body).to have_selector('meta[name="csrf-param"]', visible: false)
        expect(response.body).to have_selector('meta[name="csrf-token"]', visible: false)
      end

      it 'does not render csrf meta tags when commenting is disabled' do
        entry = create(:entry, :published, type_name: 'scrolled')

        with_forgery_protection do
          get_with_entry_env(:show, entry:, mode: :preview)
        end

        expect(response.body).not_to have_selector('meta[name="csrf-param"]', visible: false)
      end
    end

    def scrolled_seed
      JSON.parse(
        Nokogiri::HTML(response.body).at('script[data-pageflow-scrolled-seed]').text
      )
    end

    def with_forgery_protection
      ActionController::Base.allow_forgery_protection = true
      yield
    ensure
      ActionController::Base.allow_forgery_protection = false
    end
  end
end
