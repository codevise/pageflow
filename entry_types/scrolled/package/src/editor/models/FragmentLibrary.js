import Backbone from 'backbone';

import {FragmentsCollection} from '../collections/FragmentsCollection';

export const FragmentLibrary = Backbone.Model.extend({
  initialize() {
    this.fragments = new FragmentsCollection();

    this.listenTo(this, 'change:collections', this.updateFragments);
    this.updateFragments();
  },

  updateFragments() {
    this.fragments.set(fragmentAttributes(this), {library: this});
  }
});

function fragmentAttributes(library) {
  const collections = library.get('collections');

  return collections.chapters.map(chapter => {
    const sections = collections.sections.filter(
      section => section.chapterId === chapter.id
    );

    return {
      key: `${library.id}-${chapter.permaId}`,
      libraryId: library.id,
      chapterPermaId: chapter.permaId,
      kind: chapter.configuration.fragment?.kind || 'sections',
      category: chapter.configuration.fragment?.category,
      title: chapter.configuration.title,
      sections,
      collections: fragmentCollections(collections, chapter, sections)
    };
  });
}

function fragmentCollections(collections, chapter, sections) {
  const sectionIds = sections.map(section => section.id);
  const contentElements = collections.contentElements.filter(
    contentElement => sectionIds.includes(contentElement.sectionId)
  );
  const linkedEntryIds = contentElements.flatMap(
    contentElement => entryIdsOfLinks(contentElement.configuration)
  );

  return {
    ...collections,
    chapters: [chapter],
    sections,
    contentElements,
    linkedEntries: (collections.linkedEntries || []).filter(
      linkedEntry => linkedEntryIds.includes(linkedEntry.id)
    ),
    widgets: []
  };
}

function entryIdsOfLinks(value) {
  if (Array.isArray(value)) {
    return value.flatMap(entryIdsOfLinks);
  }
  else if (value && typeof value === 'object') {
    return [
      ...(value.href?.entry ? [value.href.entry] : []),
      ...Object.values(value).flatMap(entryIdsOfLinks)
    ];
  }

  return [];
}
