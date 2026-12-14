import {
  HideShowSectionMenuItem,
  DuplicateSectionMenuItem,
  InsertSectionAboveMenuItem,
  InsertSectionBelowMenuItem,
  CutoffSectionMenuItem,
  CopyPermalinkMenuItem,
  DestroySectionMenuItem,
  MoveSectionMenuItem,
  ExtractSectionsFragmentMenuItem,
  createSectionMenuItems
} from 'editor/models/sectionMenuItems';
import {SelectMoveDestinationDialogView} from 'editor/views/SelectMoveDestinationDialogView';
import {ExtractFragmentDialogView} from 'editor/views/ExtractFragmentDialogView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

import {app} from 'pageflow/editor';
import {useFakeFeatures, useFakeTranslations} from 'pageflow/testHelpers';
import {useEditorGlobals} from 'support';

jest.mock('editor/views/SelectMoveDestinationDialogView', () => ({
  SelectMoveDestinationDialogView: {
    show: jest.fn()
  }
}));

describe('SectionMenuItems', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.section_menu_items.hide': 'Hide',
    'pageflow_scrolled.editor.section_menu_items.show': 'Show',
    'pageflow_scrolled.editor.section_menu_items.duplicate': 'Duplicate',
    'pageflow_scrolled.editor.section_menu_items.insert_section_above': 'Insert above',
    'pageflow_scrolled.editor.section_menu_items.insert_section_below': 'Insert below',
    'pageflow_scrolled.editor.section_menu_items.set_cutoff': 'Set cutoff',
    'pageflow_scrolled.editor.section_menu_items.reset_cutoff': 'Reset cutoff',
    'pageflow_scrolled.editor.section_menu_items.copy_permalink': 'Copy permalink',
    'pageflow_scrolled.editor.section_menu_items.move': 'Move...',
    'pageflow_scrolled.editor.destroy_section_menu_item.destroy': 'Delete section',
    'pageflow_scrolled.editor.destroy_section_menu_item.confirm_destroy': 'Really delete this section?',
    'pageflow_scrolled.editor.extract_sections_fragment_menu_item.label':
      'Add to shared fragments',
    'pageflow_scrolled.editor.extract_sections_fragment_menu_item.extracting':
      'Adding to shared fragments...',
    'pageflow_scrolled.editor.extract_sections_fragment_menu_item.extracted':
      'Added to shared fragments',
    'pageflow_scrolled.editor.extract_sections_fragment_menu_item.failed':
      'Could not add sections.',
    'pageflow_scrolled.editor.extract_fragment.load_failed':
      'Could not load libraries.',
    'pageflow_scrolled.editor.extract_sections_fragment_menu_item.forbidden':
      'Not allowed.'
  });

  const {createEntry} = useEditorGlobals();

  describe('HideShowSectionMenuItem', () => {
    it('sets hidden configuration to true when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new HideShowSectionMenuItem({}, {section});

      menuItem.selected();

      expect(section.configuration.get('hidden')).toBe(true);
    });

    it('unsets hidden configuration when already hidden', () => {
      const entry = createEntry({
        sections: [{id: 1, configuration: {hidden: true}}]
      });
      const section = entry.sections.get(1);
      const menuItem = new HideShowSectionMenuItem({}, {section});

      menuItem.selected();

      expect(section.configuration.get('hidden')).toBeUndefined();
    });

    it('has Hide label when section is visible', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new HideShowSectionMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Hide');
    });

    it('has Show label when section is hidden', () => {
      const entry = createEntry({
        sections: [{id: 1, configuration: {hidden: true}}]
      });
      const section = entry.sections.get(1);
      const menuItem = new HideShowSectionMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Show');
    });

    it('updates label when hidden state changes', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new HideShowSectionMenuItem({}, {section});

      section.configuration.set('hidden', true);

      expect(menuItem.get('label')).toBe('Show');
    });
  });

  describe('DuplicateSectionMenuItem', () => {
    it('has Duplicate label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new DuplicateSectionMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Duplicate');
    });

    it('calls duplicateSection on chapter when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      section.chapter.duplicateSection = jest.fn();
      const menuItem = new DuplicateSectionMenuItem({}, {section});

      menuItem.selected();

      expect(section.chapter.duplicateSection).toHaveBeenCalledWith(section);
    });
  });

  describe('InsertSectionAboveMenuItem', () => {
    it('has Insert above label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new InsertSectionAboveMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Insert above');
    });

    it('calls insertSection with before option when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      section.chapter.insertSection = jest.fn();
      const menuItem = new InsertSectionAboveMenuItem({}, {section});

      menuItem.selected();

      expect(section.chapter.insertSection).toHaveBeenCalledWith({before: section});
    });
  });

  describe('InsertSectionBelowMenuItem', () => {
    it('has Insert below label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new InsertSectionBelowMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Insert below');
    });

    it('calls insertSection with after option when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      section.chapter.insertSection = jest.fn();
      const menuItem = new InsertSectionBelowMenuItem({}, {section});

      menuItem.selected();

      expect(section.chapter.insertSection).toHaveBeenCalledWith({after: section});
    });
  });

  describe('CutoffSectionMenuItem', () => {
    it('has Set cutoff label when not at section', () => {
      const entry = createEntry({
        site: {cutoff_mode_name: 'subscription_headers'},
        sections: [{id: 1, permaId: 100}]
      });
      const section = entry.sections.get(1);
      const menuItem = new CutoffSectionMenuItem({}, {
        section,
        cutoff: entry.cutoff
      });

      expect(menuItem.get('label')).toBe('Set cutoff');
    });

    it('has Reset cutoff label when at section', () => {
      const entry = createEntry({
        site: {cutoff_mode_name: 'subscription_headers'},
        metadata: {configuration: {cutoff_section_perma_id: 100}},
        sections: [{id: 1, permaId: 100}]
      });
      const section = entry.sections.get(1);
      const menuItem = new CutoffSectionMenuItem({}, {
        section,
        cutoff: entry.cutoff
      });

      expect(menuItem.get('label')).toBe('Reset cutoff');
    });

    it('sets cutoff to section when selected', () => {
      const entry = createEntry({
        site: {cutoff_mode_name: 'subscription_headers'},
        sections: [{id: 1, permaId: 100}]
      });
      const section = entry.sections.get(1);
      const menuItem = new CutoffSectionMenuItem({}, {
        section,
        cutoff: entry.cutoff
      });

      menuItem.selected();

      expect(entry.metadata.configuration.get('cutoff_section_perma_id')).toBe(100);
    });

    it('resets cutoff when already at section', () => {
      const entry = createEntry({
        site: {cutoff_mode_name: 'subscription_headers'},
        metadata: {configuration: {cutoff_section_perma_id: 100}},
        sections: [{id: 1, permaId: 100}]
      });
      const section = entry.sections.get(1);
      const menuItem = new CutoffSectionMenuItem({}, {
        section,
        cutoff: entry.cutoff
      });

      menuItem.selected();

      expect(entry.metadata.configuration.get('cutoff_section_perma_id')).toBeUndefined();
    });
  });

  describe('CopyPermalinkMenuItem', () => {
    it('has Copy permalink label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new CopyPermalinkMenuItem({}, {entry, section});

      expect(menuItem.get('label')).toBe('Copy permalink');
    });

    it('supports separated attribute', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new CopyPermalinkMenuItem({separated: true}, {entry, section});

      expect(menuItem.get('separated')).toBe(true);
    });

    it('copies permalink to clipboard when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      entry.getSectionPermalink = jest.fn().mockReturnValue('http://example.com/section');
      const section = entry.sections.get(1);
      const menuItem = new CopyPermalinkMenuItem({}, {entry, section});
      navigator.clipboard = {writeText: jest.fn()};

      menuItem.selected();

      expect(entry.getSectionPermalink).toHaveBeenCalledWith(section);
      expect(navigator.clipboard.writeText).toHaveBeenCalledWith('http://example.com/section');
    });
  });

  describe('DestroySectionMenuItem', () => {
    it('has Delete section label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new DestroySectionMenuItem({}, {section});

      expect(menuItem.get('label')).toBe('Delete section');
    });

    it('calls destroyWithDelay on section when confirmed', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      section.destroyWithDelay = jest.fn();
      const menuItem = new DestroySectionMenuItem({}, {section});
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(window.confirm).toHaveBeenCalledWith('Really delete this section?');
      expect(section.destroyWithDelay).toHaveBeenCalled();
    });
  });

  describe('MoveSectionMenuItem', () => {
    beforeEach(() => {
      SelectMoveDestinationDialogView.show.mockClear();
    });

    it('has Move label', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new MoveSectionMenuItem({}, {entry, section});

      expect(menuItem.get('label')).toBe('Move...');
    });

    it('shows dialog when selected', () => {
      const entry = createEntry({sections: [{id: 1}]});
      const section = entry.sections.get(1);
      const menuItem = new MoveSectionMenuItem({}, {entry, section});

      menuItem.selected();

      expect(SelectMoveDestinationDialogView.show).toHaveBeenCalledWith({
        entry,
        mode: 'insertPosition',
        onSelect: expect.any(Function)
      });
    });

    it('moves section after target when position is after', () => {
      const entry = createEntry({
        chapters: [{id: 10}, {id: 20}],
        sections: [
          {id: 1, chapterId: 10},
          {id: 2, chapterId: 20}
        ]
      });
      const section = entry.sections.get(1);
      const targetSection = entry.sections.get(2);
      const menuItem = new MoveSectionMenuItem({}, {entry, section});

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      targetSection.chapter.moveSection = jest.fn();
      onSelect({section: targetSection, position: 'after'});

      expect(targetSection.chapter.moveSection).toHaveBeenCalledWith(section, {after: targetSection});
    });

    it('moves section before target when position is before', () => {
      const entry = createEntry({
        chapters: [{id: 10}, {id: 20}],
        sections: [
          {id: 1, chapterId: 10},
          {id: 2, chapterId: 20}
        ]
      });
      const section = entry.sections.get(1);
      const targetSection = entry.sections.get(2);
      const menuItem = new MoveSectionMenuItem({}, {entry, section});

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      targetSection.chapter.moveSection = jest.fn();
      onSelect({section: targetSection, position: 'before'});

      expect(targetSection.chapter.moveSection).toHaveBeenCalledWith(section, {before: targetSection});
    });

    it('moves section into empty chapter when position is into', () => {
      const entry = createEntry({
        chapters: [{id: 10}, {id: 20}],
        sections: [
          {id: 1, chapterId: 10}
        ]
      });
      const section = entry.sections.get(1);
      const targetChapter = entry.chapters.get(20);
      const menuItem = new MoveSectionMenuItem({}, {entry, section});

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      targetChapter.moveSection = jest.fn();
      onSelect({chapter: targetChapter, position: 'into'});

      expect(targetChapter.moveSection).toHaveBeenCalledWith(section);
    });
  });

  describe('ExtractSectionsFragmentMenuItem', () => {
    beforeEach(() => {
      jest.spyOn(ExtractFragmentDialogView, 'show').mockImplementation(() => {});
      jest.spyOn(FragmentLibrariesCollection.prototype, 'fetch').mockResolvedValue();
    });

    afterEach(() => jest.restoreAllMocks());

    function createMenuItem(extraction, {canCreateFragmentLibrary = true} = {}) {
      const entry = createEntry({
        sections: [{id: 1}, {id: 2}],
        entryAttributes: {authorizations: {create_fragment_library: canCreateFragmentLibrary}}
      });
      entry.extractSectionsToFragmentLibrary = jest.fn().mockReturnValue(extraction);
      const sections = [entry.sections.get(1), entry.sections.get(2)];

      return {entry, sections, menuItem: new ExtractSectionsFragmentMenuItem({}, {entry, sections})};
    }

    function pendingExtraction() {
      return new Promise(() => {});
    }

    function submitName(name) {
      return ExtractFragmentDialogView.show.mock.calls[0][0].onSubmit({title: name});
    }

    it('has Add to shared fragments label', () => {
      const {menuItem} = createMenuItem(pendingExtraction());

      expect(menuItem.get('label')).toBe('Add to shared fragments');
    });

    it('extracts sections with submitted name', async () => {
      const {entry, sections, menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      submitName('Intro');

      expect(entry.extractSectionsToFragmentLibrary)
        .toHaveBeenCalledWith(sections, {title: 'Intro'});
    });

    it('is disabled while extraction is pending', async () => {
      const {menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      submitName('Intro');

      expect(menuItem.get('label')).toBe('Adding to shared fragments...');
      expect(menuItem.get('disabled')).toBe(true);
    });

    it('stays disabled once sections have been added', async () => {
      const {menuItem} = createMenuItem(Promise.resolve());

      await menuItem.selected();
      await submitName('Intro');

      expect(menuItem.get('label')).toBe('Added to shared fragments');
      expect(menuItem.get('disabled')).toBe(true);
    });

    it('is enabled again and reports error when extraction fails', async () => {
      const {menuItem} = createMenuItem(Promise.reject({status: 500}));
      const errors = [];
      app.on('error', error => errors.push(error.message));

      await menuItem.selected();
      await submitName('Intro');

      expect(menuItem.get('label')).toBe('Add to shared fragments');
      expect(menuItem.get('disabled')).toBe(false);
      expect(errors).toEqual(['Could not add sections.']);
      app.off('error');
    });

    it('shows dialog with libraries and fragment kind', async () => {
      const {menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();

      expect(ExtractFragmentDialogView.show).toHaveBeenCalledWith(expect.objectContaining({
        kind: 'sections',
        libraries: expect.any(FragmentLibrariesCollection)
      }));
    });

    it('tells dialog whether user may create library', async () => {
      const {menuItem} = createMenuItem(pendingExtraction(), {canCreateFragmentLibrary: false});
      FragmentLibrariesCollection.prototype.fetch.mockImplementation(function() {
        this.set([{id: 5, canUpdate: true, collections: emptyCollections()}]);
        return Promise.resolve();
      });

      await menuItem.selected();

      expect(ExtractFragmentDialogView.show).toHaveBeenCalledWith(expect.objectContaining({
        canCreateLibrary: false
      }));
    });

    it('passes category and library to extraction', async () => {
      const {entry, sections, menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      ExtractFragmentDialogView.show.mock.calls[0][0].onSubmit({
        title: 'Intro', category: 'Intros', libraryId: 5, newLibraryTitle: undefined
      });

      expect(entry.extractSectionsToFragmentLibrary).toHaveBeenCalledWith(sections, {
        title: 'Intro', category: 'Intros', libraryId: 5, newLibraryTitle: undefined
      });
    });

    it('reports error when libraries cannot be loaded', async () => {
      FragmentLibrariesCollection.prototype.fetch.mockRejectedValue({status: 500});
      const {menuItem} = createMenuItem(pendingExtraction());
      const errors = [];
      app.on('error', error => errors.push(error.message));

      await menuItem.selected();

      expect(ExtractFragmentDialogView.show).not.toHaveBeenCalled();
      expect(errors).toEqual(['Could not load libraries.']);
      app.off('error');
    });

    it('reports missing permission', async () => {
      const {menuItem} = createMenuItem(Promise.reject({status: 403}));
      const errors = [];
      app.on('error', error => errors.push(error.message));

      await menuItem.selected();
      await submitName('Intro');

      expect(errors).toEqual(['Not allowed.']);
      app.off('error');
    });

    function emptyCollections() {
      return {chapters: [], sections: [], contentElements: []};
    }
  });

  describe('createSectionMenuItems', () => {
    it('does not offer adding section to shared fragments by default', () => {
      const entry = createEntry({sections: [{id: 1}]});

      const items = createSectionMenuItems({entry, section: entry.sections.get(1)});

      expect(items.map(item => item.get('label'))).not.toContain('Add to shared fragments');
    });

    it('separates copy permalink item by default', () => {
      const entry = createEntry({sections: [{id: 1}]});

      const items = createSectionMenuItems({entry, section: entry.sections.get(1)});

      expect(items.find(item => item.get('label') === 'Copy permalink').get('separated'))
        .toBe(true);
    });

    describe('with fragments feature', () => {
      useFakeFeatures('editor', ['fragments']);

      it('does not offer adding section without library to add to', () => {
        const entry = createEntry({sections: [{id: 1}]});

        const items = createSectionMenuItems({entry, section: entry.sections.get(1)});

        expect(items.map(item => item.get('label'))).not.toContain('Add to shared fragments');
      });

      it('offers adding section to shared fragments', () => {
        const entry = createEntry({
          sections: [{id: 1}],
          entryAttributes: {authorizations: {add_to_fragment_libraries: true}}
        });

        const items = createSectionMenuItems({entry, section: entry.sections.get(1)});
        const item = items.find(item => item.get('label') === 'Add to shared fragments');

        expect(item.sections).toEqual([entry.sections.get(1)]);
      });

      it('separates adding to shared fragments instead of copy permalink item', () => {
        const entry = createEntry({
          sections: [{id: 1}],
          entryAttributes: {authorizations: {add_to_fragment_libraries: true}}
        });

        const items = createSectionMenuItems({entry, section: entry.sections.get(1)});

        expect(items.find(item => item.get('label') === 'Add to shared fragments')
          .get('separated')).toBe(true);
        expect(items.find(item => item.get('label') === 'Copy permalink').get('separated'))
          .toBeFalsy();
      });
    });
  });
});
