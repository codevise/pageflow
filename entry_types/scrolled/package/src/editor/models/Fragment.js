import Backbone from 'backbone';

const appearanceKeys = ['layout', 'appearance', 'invert'];

export const Fragment = Backbone.Model.extend({
  idAttribute: 'key',

  initialize(attributes, options = {}) {
    this.library = options.library;
  },

  url() {
    return `${this.library.url()}/fragments/${this.get('chapterPermaId')}`;
  },

  firstSectionPermaId() {
    return this.get('sections')[0]?.permaId;
  },

  seed(entrySeed, {section} = {}) {
    const collections = this.seedCollections(entrySeed);

    return {
      ...entrySeed,
      collections: section ?
                   withAppearanceOf(section, {
                     collections,
                     sectionPermaId: this.firstSectionPermaId()
                   }) :
                   collections
    };
  },

  seedCollections(entrySeed) {
    return {
      ...entrySeed.collections,
      ...this.get('collections')
    };
  }
});

function withAppearanceOf(section, {collections, sectionPermaId}) {
  const configuration = pick(section.configuration.attributes, appearanceKeys);

  return {
    ...collections,
    sections: collections.sections.map(item =>
      item.permaId === sectionPermaId ?
      {...item, configuration} :
      item
    )
  };
}

function pick(attributes, keys) {
  return keys.reduce((result, key) => (
    key in attributes ? {...result, [key]: attributes[key]} : result
  ), {});
}
