import $ from 'jquery';
import {Entry, ListSelection, editor} from 'pageflow/editor';
import I18n from 'i18n-js';
import {features} from 'pageflow/frontend';
import {createReviewSession} from 'pageflow/review';
import {watchNotifyingComments} from 'pageflow-scrolled/review';

import {ConsentVendors} from '../ConsentVendors';

import {
  StorylinesCollection,
  ChaptersCollection,
  SectionsCollection,
  ContentElementsCollection
} from '../../collections';
import {FragmentLibrariesCollection} from '../../collections/FragmentLibrariesCollection';
import {LinkableEntriesCollection} from '../../collections/LinkableEntriesCollection';
import {LinkedEntriesCollection} from '../../collections/LinkedEntriesCollection';
import {TrashItemsCollection} from '../../collections/TrashItemsCollection';

import {CommentDisplayFilter} from '../CommentDisplayFilter';
import {ContentElement} from '../ContentElement';
import {Cutoff} from '../Cutoff';
import {configurationPlace} from '../configurationPlace';
import settingsPictogram from '../../views/images/settingsPictogram.svg';

import {insertContentElement} from './insertContentElement';
import {insertContentElements} from './insertContentElements';
import {moveContentElement} from './moveContentElement';
import {deleteContentElements} from './deleteContentElements';
import {duplicateContentElement} from './duplicateContentElement';
import {watchFileReferences} from './fileReferences';
import {updateContentElement} from './updateContentElement';

import {sortColors} from './sortColors';
import {Scale} from '../../../shared/Scale';
import {getChapterSlugs} from '../../utils/chapterSlug';

const typographySizeSuffixes = ['xxxl', 'xxl', 'xl', 'lg', 'md', 'sm', 'xs', 'xxs', 'xxxs'];

const scaleDefaultPropertyNames = {
  sectionPaddingTop: 'sectionDefaultPaddingTop',
  sectionPaddingBottom: 'sectionDefaultPaddingBottom',
  contentElementBoxBorderRadius: 'contentElementBoxBorderRadius',
  contentElementMargin: 'contentElementMarginStyleDefault',
  contentElementBoxShadow: 'contentElementBoxShadowStyleDefault'
};

const defaultAspectRatios = [{
  name: 'wide',
  ratio: 9 / 16
}, {
  name: 'narrow',
  ratio: 3 / 4
}, {
  name: 'square',
  ratio: 1
}, {
  name: 'portrait',
  ratio: 4 / 3
}, {
  name: 'tall',
  ratio: 16 / 9
}];

export const ScrolledEntry = Entry.extend({
  setupFromEntryTypeSeed(seed) {
    this.consentVendors = new ConsentVendors({urlMatchers: seed.consentVendorUrlMatchers});
    this.fragmentLibraries = new FragmentLibrariesCollection();

    this.contentElements = new ContentElementsCollection(seed.collections.contentElements);
    this.sections = new SectionsCollection(seed.collections.sections,
                                           {contentElements: this.contentElements});
    this.chapters = new ChaptersCollection(seed.collections.chapters,
                                           {sections: this.sections,
                                            entry: this});
    this.chapters.parentModel = this;

    this.storylines = new StorylinesCollection(seed.collections.storylines,
                                               {chapters: this.chapters,
                                                entry: this});
    this.chapters.sort();

    this.listenTo(this.chapters,
                  'add remove sort change:permaId change:configuration:title',
                  this.updateChapterSlugs);
    this.updateChapterSlugs();

    this.sections.sort();

    this.linkedEntries = new LinkedEntriesCollection(seed.collections.linkedEntries);
    this.linkableEntries = new LinkableEntriesCollection();
    this.trashItems = new TrashItemsCollection([], {entry: this});

    this.cutoff = new Cutoff({entry: this});

    this.markedSections = new ListSelection();
    this.listenTo(this.sections, 'remove', section => this.markedSections.remove(section));

    editor.failures.watch(this.contentElements);
    editor.failures.watch(this.sections);
    editor.failures.watch(this.chapters);

    this.listenTo(this.chapters, 'destroy', this.markUnseenTrashItems);
    this.listenTo(this.sections, 'destroy', this.markUnseenTrashItems);

    editor.savingRecords.watch(this.contentElements);
    editor.savingRecords.watch(this.sections);
    editor.savingRecords.watch(this.chapters);

    this.scrolledSeed = seed;
    this.fileReferencesIndex = watchFileReferences(this);

    this.commentDisplayFilter = new CommentDisplayFilter();

    if (features.isEnabled('commenting')) {
      this.reviewSession = createReviewSession({entryId: this.id});
      watchNotifyingComments({entry: this, session: this.reviewSession});
    }
  },

  insertContentElement(attributes, {id, at, splitPoint}) {
    if (at === 'backdropOfSection') {
      const section = this.sections.get(id)

      const contentElement = this.insertContentElement(
        {
          ...attributes,
          configuration: {
            position: 'backdrop'
          }
        },
        (section.contentElements.length > 0) ?
        {id: section.contentElements.first(), at: 'before'} :
        {id, at: 'endOfSection'}
      );

      contentElement.once('change:id', () => {
        section.configuration.set('backdropContentElement', contentElement.get('permaId'));
      });

      return contentElement;
    }
    else if (at === 'endOfSection') {
      const contentElement = new ContentElement({
        position: this.contentElements.length,
        ...attributes
      });
      contentElement.applyDefaultConfiguration({entry: this});

      this.sections.get(id).contentElements.add(contentElement);
      contentElement.save();

      contentElement.once('sync', () => {
        this.trigger('selectContentElement', contentElement);
      });

      return contentElement;
    }
    else {
      return insertContentElement(this,
                                  this.contentElements.get(id),
                                  attributes,
                                  {at, splitPoint});
    }
  },

  insertContentElementFragment(fragment, {id, at, splitPoint}) {
    return Promise.resolve($.ajax({
      url: `${this.url()}/scrolled/content_element_fragment_preparations`,
      type: 'POST',
      dataType: 'json',
      data: {
        fragment: {
          entry_id: fragment.get('libraryId'),
          chapter_perma_id: fragment.get('chapterPermaId')
        }
      }
    })).then(attributesList => {
      this.linkedEntries.mergeLinkedEntries(
        fragment.get('collections')?.linkedEntries || []
      );

      return Promise.resolve(this.refreshFiles()).then(() => {
        if (at === 'endOfSection') {
          const section = this.sections.get(id);

          return insertContentElements(this, section, attributesList,
                                       {sibling: section.contentElements.last(), at});
        }
        else {
          const sibling = this.contentElements.get(id);

          return insertContentElements(this, sibling.section, attributesList,
                                       {sibling, at, splitPoint});
        }
      });
    });
  },

  moveContentElement(
    {id: movedId, range: movedRange},
    {id, at, splitPoint},
    {success} = {}
  ) {
    moveContentElement(this, this.contentElements.get(movedId), {
      range: movedRange,
      sibling: this.contentElements.get(id),
      at,
      splitPoint,
      success
    });
  },

  updateContentElement(contentElement, configuration, options = {}) {
    updateContentElement(this, contentElement, configuration, options);
  },

  markUnseenTrashItems() {
    this.set('hasUnseenTrashItems', true);
  },

  deleteContentElement(contentElement) {
    deleteContentElements(this, [{id: contentElement.id}]);
  },

  deleteContentElements(items) {
    deleteContentElements(this, items);
  },

  duplicateContentElement(contentElement) {
    return duplicateContentElement(this, contentElement);
  },

  extractContentElementsToFragmentLibrary(items, options = {}) {
    return Promise.resolve($.ajax({
      url: `${this.url()}/scrolled/content_element_fragment_extractions`,
      type: 'POST',
      data: {
        content_element_ids: items.map(({id}) => id),
        ...fragmentExtractionParams(options)
      }
    })).then(() => this.fragmentLibraries.invalidate());
  },

  extractSectionsToFragmentLibrary(sections, options = {}) {
    return Promise.resolve($.ajax({
      url: `${this.url()}/scrolled/section_fragment_extractions`,
      type: 'POST',
      data: {
        section_ids: sections.map(section => section.id),
        ...fragmentExtractionParams(options)
      }
    })).then(() => this.fragmentLibraries.invalidate());
  },

  fileReferences() {
    return this.fileReferencesIndex;
  },

  getConfigurationPlace() {
    return configurationPlace({
      subject: I18n.t('pageflow_scrolled.editor.configuration_places.entry'),
      detail: I18n.t('activerecord.attributes.pageflow/entry.share_image_id'),
      pictogram: settingsPictogram,
      select: () => editor.navigate('/meta_data/social', {trigger: true})
    });
  },

  getTypographyVariants({contentElement, prefix}) {
    const typographyRuleNames = Object.keys(
      this.scrolledSeed.config.theme.options.typography || {}
    );
    const legacyTypographyVariants = this.scrolledSeed.legacyTypographyVariants || {}

    const rulePrefix = [
      ...[contentElement.get('typeName'), prefix].filter(Boolean),
      ''
    ].join('-')

    const ruleNames = typographyRuleNames
      .filter(
        name => name.indexOf(rulePrefix) === 0
      )
      .filter(
        name => !legacyTypographyVariants[name.split('-').pop()]
      )
      .filter(
        name => !typographySizeSuffixes.includes(name.split('-').pop())
      );
    const values = ruleNames.map(
      name => name.split('-').pop()
    );
    const texts = ruleNames.map(name =>
      I18n.t(
        `pageflow_scrolled.editor.themes.${this.metadata.get('theme_name')}` +
        `.typography_variants.${name}`,
        {defaultValue: I18n.t(`pageflow_scrolled.editor.typography_variants.${name}`)}
      )
    );

    return [values, texts];
  },

  getTypographySizes({contentElement, scaleCategory, prefix, texts: textsOption, order = 'desc'}) {
    const typographyRules = this.scrolledSeed.config.theme.options.typography || {};

    const rulePrefix = [
      scaleCategory || contentElement.get('typeName'),
      prefix
    ].filter(Boolean).join('-')

    const suffixes = order === 'asc' ? [...typographySizeSuffixes].reverse() : typographySizeSuffixes;

    const values = suffixes
      .filter(sizeSuffix =>
        typographyRules[`${rulePrefix}-${sizeSuffix}`] || sizeSuffix === 'md'
      )

    const translationKey = textsOption === 'short' ? 'typography_sizes.short' : 'typography_sizes';

    const texts = values.map(name =>
      I18n.t(
        `pageflow_scrolled.editor.themes.${this.metadata.get('theme_name')}` +
        `.${translationKey}.${name}`,
        {defaultValue: I18n.t(`pageflow_scrolled.editor.${translationKey}.${name}`)}
      )
    );

    return [values, texts];
  },

  createLegacyTypographyVariantDelegator({
    model, paletteColorPropertyName
  }) {
    const delegator = Object.create(model)
    const mapping = this.scrolledSeed.legacyTypographyVariants || {};

    delegator.get = function(name) {
      const result = model.get(name);

      if (name === 'typographyVariant') {
        return mapping[result] ? mapping[result].variant : result;
      }
      else if (name === 'typographySize') {
        return mapping[model.get('typographyVariant')]?.size || result;
      }
      else if (name === paletteColorPropertyName) {
        return mapping[model.get('typographyVariant')]?.paletteColor || result;
      }

      return result;
    };

    delegator.set = function(name, value) {
      const mappedProperties = mapping[model.get('typographyVariant')];

      if ((name === paletteColorPropertyName || name === 'typographySize') &&
          mappedProperties) {
        const changes = {
          typographyVariant: mapping[model.get('typographyVariant')].variant
        };

        if (!model.has('typographySize')) {
          changes.typographySize = mappedProperties.size;
        }

        if (!model.has(paletteColorPropertyName)) {
          changes[paletteColorPropertyName] = mappedProperties.paletteColor;
        }

        changes[name] = value;

        model.set(changes);
      }
      else {
        model.set.apply(this, arguments);
      }
    };

    return delegator;
  },

  getContentElementVariants({contentElement}) {
    return this.getComponentVariants({
      name: contentElement.get('typeName'),
      translationKeysScope: 'content_element_variants'
    });
  },

  getComponentVariants({name, translationKeysScope = 'component_variants'}) {
    const scopeNames = Object.keys(
      this.scrolledSeed.config.theme.options.properties || {}
    );

    const scopeNamePrefix = `${name}-`;
    const matchingScopeNames = scopeNames.filter(
      name => name.indexOf(scopeNamePrefix) === 0
    );

    const values = matchingScopeNames.map(
      name => name.replace(scopeNamePrefix, '')
    );
    const texts = matchingScopeNames.map(name =>
      I18n.t(
        `pageflow_scrolled.editor.themes.${this.metadata.get('theme_name')}` +
        `.${translationKeysScope}.${name}`,
        {defaultValue: I18n.t(`pageflow_scrolled.editor.${translationKeysScope}.${name}`)}
      )
    );

    return [values, texts]
  },

  getSectionPermalink(section) {
    return `${this.get('pretty_url')}#section-${section.get('permaId')}`;
  },

  getChapterPermalink(chapter) {
    return `${this.get('pretty_url')}#${chapter.get('chapterSlug')}`;
  },

  updateChapterSlugs() {
    const chapterSlugs = getChapterSlugs(this.chapters.map(chapter => ({
      permaId: chapter.get('permaId'),
      configuration: chapter.configuration.attributes
    })));

    this.chapters.each(chapter =>
      chapter.set('chapterSlug', chapterSlugs[chapter.get('permaId')])
    );
  },

  getPaletteColors({name} = {}) {
    const themeOptions = this.scrolledSeed.config.theme.options

    const values = (
      name ?
      (themeOptions.palettes?.[name] || []) :
      Object.keys(themeOptions.properties?.root || {}).filter(
        key => key.indexOf('paletteColor') === 0
      )
    ).map(
      key => dasherize(key.replace('paletteColor', ''))
    );

    const texts = values.map(underscore).map(name =>
      I18n.t(
        `pageflow_scrolled.editor.themes.${this.metadata.get('theme_name')}` +
        `.palette_colors.${name}`,
        {defaultValue: I18n.t(`pageflow_scrolled.editor.palette_colors.${name}`)}
      )
    );

    return [values, texts];
  },

  getAspectRatios(options = {}) {
    const sortedValues = this._getDefinedAspectRatios()
      .sort((a, b) => a.ratio - b.ratio)
      .map(({name}) => name);

    if (options.includeOriginal) {
      sortedValues.push('original');
    }

    const texts = sortedValues.map(name =>
      I18n.t(
        `pageflow_scrolled.editor.themes.${this.metadata.get('theme_name')}` +
        `.aspect_ratios.${name}`,
        {defaultValue: I18n.t(`pageflow_scrolled.editor.aspect_ratios.${name}`)}
      )
    );

    return [sortedValues, texts];
  },

  getAspectRatio(name) {
    return this._getDefinedAspectRatios()
      .find(aspectRatio => aspectRatio.name === name)?.ratio;
  },

  _getDefinedAspectRatios() {
    const themeOptions = this.scrolledSeed.config.theme.options;
    const root = themeOptions.properties?.root || {};

    const customRatios = Object.entries(root)
                               .filter(([key]) => key.indexOf('aspectRatio') === 0)
                               .map(([key, value]) => ({
                                 name: dasherize(key.replace('aspectRatio', '')),
                                 ratio: parseFloat(value)
                               }));

    return Array.from(
      new Map(defaultAspectRatios.concat(customRatios)
                                 .map(aspectRatio => [aspectRatio.name, aspectRatio]))
        .values()
    );
  },

  getScale(scaleName, {
    scope,
    defaultValuePropertyName = scaleDefaultPropertyNames[scaleName]
  } = {}) {
    const theme = this.scrolledSeed.config.theme;

    return Scale({
      scaleName,
      themeProperties: theme.options.properties || {},
      scaleTranslations: theme.translations?.scales || {},
      defaultValuePropertyName,
      scope
    });
  },

  getUsedContentElementColors(propertyName) {
    const colors = new Set();

    this.contentElements.forEach(contentElement => {
      colors.add(contentElement.configuration.get(propertyName));
    });

    return sortColors([...colors].filter(Boolean));
  },

  getUsedSectionBackgroundColors() {
    const colors = new Set();

    this.sections.forEach(section => {
      const appearance = section.configuration.get('appearance');

      if (section.configuration.get('backdropType') === 'color') {
        colors.add(section.configuration.get('backdropColor'));
      }

      if (appearance === 'cards') {
        colors.add(section.configuration.get('cardSurfaceColor'));
      }

      if (appearance === 'split') {
        colors.add(section.configuration.get('splitOverlayColor'));
      }

      if (!appearance || appearance === 'shadow') {
        colors.add(section.configuration.get('shadowColor'));
      }
    });

    return sortColors([...colors].filter(Boolean));
  },

  getBackgroundColorPresets() {
    const presets = this.scrolledSeed.config.theme.options.presets || {};

    return (presets.backgroundColors || []).map(({value, name}) => ({
      value,
      text: name || value
    }));
  },

  getThemeProperties() {
    return this.scrolledSeed.config.theme.options.properties || {};
  },

  supportsSectionWidths() {
    const properties = this.getThemeProperties();

    return Object.keys(properties.root || {}).some(key =>
      key.startsWith('narrowSection')
    );
  },

  isCurrentSectionInExcursion() {
    return !!this.get('currentExcursionId');
  },

  isFragmentLibrary() {
    return !!this.get('fragment_library');
  },

  canExtractFragments() {
    return features.isEnabled('fragments') && this.isAuthorized('add_to_fragment_libraries');
  }
});

function fragmentExtractionParams({title, category, libraryId, newLibraryTitle}) {
  return Object.fromEntries(Object.entries({
    title,
    category,
    library_id: libraryId,
    new_library_title: newLibraryTitle
  }).filter(([, value]) => value !== undefined));
}

function dasherize(text) {
  return (
    text[0] +
    text.slice(1).replace('_', '-').replace(/[A-Z]/g, match => `-${match}`)
  ).toLowerCase();
}

function underscore(dasherizedWord) {
  return dasherizedWord.replace(/-/g, '_')
}
