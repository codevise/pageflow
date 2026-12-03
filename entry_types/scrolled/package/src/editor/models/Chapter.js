import $ from 'jquery';
import Backbone from 'backbone';
import I18n from 'i18n-js';

import {
  configurationContainer,
  entryTypeEditorControllerUrls,
  failureTracking,
  delayedDestroying,
  ForeignKeySubsetCollection
} from 'pageflow/editor';

import {Section} from './Section';

export const Chapter = Backbone.Model.extend({
  mixins: [
    configurationContainer({
      autoSave: true,
      includeAttributesInJSON: ['position']
    }),
    delayedDestroying,
    entryTypeEditorControllerUrls.forModel({resources: 'chapters'}),
    failureTracking
  ],

  initialize(attributes, options) {
    this.sections = new ForeignKeySubsetCollection({
      parent: options.sections,
      parentModel: this,
      foreignKeyAttribute: 'chapterId',
      parentReferenceAttribute: 'chapter',
      autoConsolidatePositions: false
    });
    this.entry = options.entry;
  },

  getDisplayTitle() {
    return this.configuration.get('title') ||
           I18n.t('pageflow_scrolled.editor.chapter_item.unnamed')
  },

  getDisplayName() {
    return this.configuration.get('title') ||
           (this.isExcursion() ?
            I18n.t('pageflow_scrolled.editor.chapter_item.excursion') :
            this.getDisplayNumber());
  },

  getDisplayNumber() {
    if (this.entry.isFragmentLibrary()) {
      return I18n.t(this.fragmentKind() === 'contentElements' ?
                    'pageflow_scrolled.editor.chapter_item.content_elements_fragment' :
                    'pageflow_scrolled.editor.chapter_item.sections_fragment');
    }

    if (this.storyline.isMain()) {
      return I18n.t('pageflow_scrolled.editor.chapter_item.chapter') + ' ' +
             (this.storyline.chapters.indexOf(this) + 1);
    }
  },

  fragmentKind() {
    return this.configuration.get('fragment')?.kind || 'sections';
  },

  isExcursion() {
    return !this.storyline.isMain();
  },

  toggleExcursion() {
    const targetStoryline = this.isExcursion() ?
                            this.entry.storylines.main() :
                            this.entry.storylines.excursions();

    targetStoryline.appendChapter(this);

    if (this.sections.length) {
      this.entry.trigger('selectSection', this.sections.first());
      this.entry.trigger('scrollToSection', this.sections.first());
    }
  },

  addSection(attributes, options = {}) {
    const defaultConfiguration = options.skipDefaults ? {} : {
      transition: this.entry.metadata.configuration.get('defaultTransition'),
      layout: this.entry.metadata.configuration.get('defaultSectionLayout'),
      appearance: this.entry.metadata.configuration.get('defaultSectionAppearance'),
      paddingTop: this.entry.metadata.configuration.get('defaultSectionPaddingTop'),
      paddingBottom: this.entry.metadata.configuration.get('defaultSectionPaddingBottom')
    };

    const section = this.sections.create(
      new Section(
        {
          position: this.sections.length ? Math.max(...this.sections.pluck('position')) + 1 : 0,
          chapterId: this.id,
          configuration: defaultConfiguration,
          ...attributes
        },
        {
          contentElements: this.entry.contentElements
        }
      ),
      options
    );

    section.once('sync', (model, response) => {
      this.entry.trigger('selectSection', section);
      this.entry.trigger('scrollToSection', section);

      section.configuration.set(response.configuration, {autoSave: false});
      section.contentElements.add(response.contentElements);
    });

    return section;
  },

  insertSection({before, after}, options) {
    const position = before ? before.get('position') : after.get('position') + 1;

    this.sections.each((section) => {
      if (section.get('position') >= position) {
        section.set('position', section.get('position') + 1);
      }
    });

    const newSection = this.addSection({position}, options);

    this.sections.sort();
    return newSection;
  },

  insertFragment(fragment) {
    return $.ajax({
      url: `${this.url()}/section_fragment_insertions`,
      type: 'POST',
      dataType: 'json',
      data: {
        fragment: {
          entry_id: fragment.get('libraryId'),
          chapter_perma_id: fragment.get('chapterPermaId')
        }
      }
    }).then(sections => {
      this.entry.linkedEntries.mergeLinkedEntries(
        fragment.get('collections')?.linkedEntries || []
      );

      return this.entry.refreshFiles().then(() => this.addFragmentSections(sections));
    });
  },

  addFragmentSections(sectionsAttributes) {
    const sections = sectionsAttributes.map(({contentElements, ...attributes}) => {
      this.sections.add(attributes, {contentElements: this.entry.contentElements});

      this.entry.contentElements.add(contentElements);

      return this.sections.get(attributes.id);
    });

    this.sections.sort();

    if (sections.length) {
      this.entry.trigger('selectSection', sections[0]);
      this.entry.trigger('scrollToSection', sections[0]);
    }

    return sections;
  },

  duplicateSection(section) {
    const newSection = this.insertSection({after: section}, {
      url: `${section.url()}/duplicate`,
      skipDefaults: true
    });

    return newSection;
  },

  restoreSection(trashItem, {position}) {
    const section = this.addSection({position}, {
      url: `${trashItem.url()}/restore`,
      skipDefaults: true,
      wait: true,
      success: () => {
        this.sections.each(sibling => {
          if (sibling !== section && sibling.get('position') >= position) {
            sibling.set('position', sibling.get('position') + 1);
          }
        });

        this.sections.sort();
      }
    });

    return section;
  },

  moveSection(section, {after, before} = {}) {
    const targetSection = after || before;
    const sourceChapter = section.chapter;

    reindexPositions(
      sectionsInNewOrder(this.sections, section, targetSection, Boolean(after))
    );

    if (sourceChapter !== this) {
      this.sections.add(section);
    }

    this.sections.sort();
    this.sections.saveOrder();

    this.entry.trigger('selectSection', section);
    this.entry.trigger('scrollToSection', section);
  }
});

function sectionsInNewOrder(sections, section, targetSection, after) {
  const result = sections.filter(s => s !== section);

  if (!targetSection) {
    result.push(section);
    return result;
  }

  const targetIndex = result.indexOf(targetSection);
  const insertIndex = after ? targetIndex + 1 : targetIndex;

  result.splice(insertIndex, 0, section);

  return result;
}

function reindexPositions(sections) {
  sections.forEach((section, index) => section.set('position', index));
}
