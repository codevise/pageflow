require 'spec_helper'

module Pageflow
  describe EntriesFeed do
    it 'uses site title as feed title' do
      site = create(:site, title: 'Example Blog', cname: 'pageflow.example.com')
      feed = EntriesFeed.for(site:, locale: 'en')

      expect(feed.title).to eq('Example Blog')
    end

    it 'falls back to site host for feed title' do
      site = create(:site, cname: 'pageflow.example.com')
      feed = EntriesFeed.for(site:, locale: 'en')

      expect(feed.title).to eq('pageflow.example.com')
    end

    it 'sorts entries by first publication date' do
      site = create(:site, cname: 'pageflow.example.com')
      create(:entry,
             :published,
             site:,
             first_published_at: 10.days.ago,
             published_revision_attributes: {
               title: 'Story Two',
               locale: 'en'
             })
      create(:entry,
             :published,
             site:,
             first_published_at: 1.month.ago,
             published_revision_attributes: {
               title: 'Story One',
               locale: 'en'
             })
      create(:entry,
             :published,
             site:,
             first_published_at: 1.day.ago,
             published_revision_attributes: {
               title: 'Story Three',
               locale: 'en'
             })
      feed = EntriesFeed.for(site:, locale: 'en')

      expect(
        feed.entries.map(&:title)
      ).to eq(['Story Three', 'Story Two', 'Story One'])
    end

    it 'contains only the 50 most recently published entries' do
      site = create(:site, cname: 'pageflow.example.com')
      create(:entry,
             :published,
             site:,
             first_published_at: 1.year.ago,
             published_revision_attributes: {
               title: 'Oldest Story',
               locale: 'en'
             })
      50.times do |i|
        create(:entry,
               :published,
               site:,
               first_published_at: i.days.ago,
               published_revision_attributes: {
                 title: "Story #{i}",
                 locale: 'en'
               })
      end
      feed = EntriesFeed.for(site:, locale: 'en')

      expect(feed.entries.size).to eq(50)
      expect(feed.entries.map(&:title)).not_to include('Oldest Story')
    end

    it 'uses most recent publicated date for updated at' do
      site = create(:site, cname: 'pageflow.example.com')
      create(:entry,
             :published,
             site:,
             first_published_at: 10.days.ago,
             published_revision_attributes: {
               published_at: 2.days.ago,
               title: 'Story Two',
               locale: 'en'
             })
      create(:entry,
             :published,
             site:,
             first_published_at: 1.month.ago,
             published_revision_attributes: {
               published_at: 1.month.ago,
               title: 'Story One',
               locale: 'en'
             })
      feed = EntriesFeed.for(site:, locale: 'en')

      expect(feed.updated_at).to eq(2.days.ago)
    end
  end
end
