import {
  DestroyContentElementMenuItem,
  DestroyContentElementsMenuItem,
  DuplicateContentElementMenuItem,
  ExtractContentElementsFragmentMenuItem,
  MoveContentElementMenuItem,
  SelectMultipleContentElementsMenuItem
} from 'editor/models/contentElementMenuItems';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';
import {SelectMoveDestinationDialogView} from 'editor/views/SelectMoveDestinationDialogView';
import {ExtractFragmentDialogView} from 'editor/views/ExtractFragmentDialogView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

import {app} from 'pageflow/editor';
import {useFakeTranslations} from 'pageflow/testHelpers';
import {factories, normalizeSeed} from 'support';

jest.mock('editor/views/SelectMoveDestinationDialogView', () => ({
  SelectMoveDestinationDialogView: {
    show: jest.fn()
  }
}));

describe('ContentElementMenuItems', () => {
  describe('DuplicateContentElementMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.duplicate_content_element_menu_item.label': 'Duplicate element',
      'pageflow_scrolled.editor.duplicate_content_element_menu_item.selection_label': 'Duplicate selection'
    });

    it('has Duplicate element label', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new DuplicateContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Duplicate element');
    });

    it('has Duplicate selection label when handleDuplicate is defined', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {handleDuplicate() {}});

      const menuItem = new DuplicateContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Duplicate selection');
    });

    it('calls duplicateContentElement on entry when selected', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      entry.duplicateContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new DuplicateContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      expect(entry.duplicateContentElement).toHaveBeenCalledWith(contentElement);
    });

    it('calls handleDuplicate instead of duplicateContentElement if defined', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      const handleDuplicate = jest.fn();
      entry.duplicateContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {handleDuplicate});

      const menuItem = new DuplicateContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      expect(handleDuplicate).toHaveBeenCalledWith(contentElement);
      expect(entry.duplicateContentElement).not.toHaveBeenCalled();
    });
  });

  describe('DestroyContentElementMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.destroy_content_element_menu_item.destroy': 'Delete element',
      'pageflow_scrolled.editor.destroy_content_element_menu_item.selection_label': 'Delete selection',
      'pageflow_scrolled.editor.destroy_content_element_menu_item.confirm_destroy': 'Really delete this element?'
    });

    it('has Delete element label', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Delete element');
    });

    it('has Delete selection label when handleDestroy is defined', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {handleDestroy() {}});

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Delete selection');
    });

    it('calls deleteContentElement on entry when confirmed', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      entry.deleteContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(window.confirm).toHaveBeenCalledWith('Really delete this element?');
      expect(entry.deleteContentElement).toHaveBeenCalledWith(contentElement);
    });

    it('calls handleDestroy if content element type defines it', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      const handleDestroy = jest.fn();
      entry.deleteContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {handleDestroy});

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(handleDestroy).toHaveBeenCalledWith(contentElement);
      expect(entry.deleteContentElement).toHaveBeenCalled();
    });

    it('does not call deleteContentElement if handleDestroy returns false', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      entry.deleteContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {
        handleDestroy() {
          return false;
        }
      });

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(entry.deleteContentElement).not.toHaveBeenCalled();
    });

    it('does not delete when cancelled', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      entry.deleteContentElement = jest.fn();
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new DestroyContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });
      window.confirm = jest.fn().mockReturnValue(false);

      menuItem.selected();

      expect(entry.deleteContentElement).not.toHaveBeenCalled();
    });
  });

  describe('MoveContentElementMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.content_element_menu_items.move': 'Move...',
      'pageflow_scrolled.editor.content_element_menu_items.move_selection': 'Move selection...'
    });

    beforeEach(() => {
      SelectMoveDestinationDialogView.show.mockClear();
    });

    it('has Move label', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Move...');
    });

    it('has Move selection label when handleMove is defined', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {handleMove() {}});

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      expect(menuItem.get('label')).toBe('Move selection...');
    });

    it('shows dialog when selected', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}]
        })
      });
      const contentElement = entry.contentElements.get(1);
      editor.contentElementTypes.register('textBlock', {});

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      expect(SelectMoveDestinationDialogView.show).toHaveBeenCalledWith({
        entry,
        mode: 'sectionPart',
        onSelect: expect.any(Function)
      });
    });

    it('moves content element to beginning and scrolls on success', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          sections: [{id: 10}, {id: 20}],
          contentElements: [
            {id: 1, sectionId: 10, typeName: 'textBlock'},
            {id: 2, sectionId: 20, typeName: 'textBlock'},
            {id: 3, sectionId: 20, typeName: 'textBlock'}
          ]
        })
      });
      const contentElement = entry.contentElements.get(1);
      const targetSection = entry.sections.get(20);
      editor.contentElementTypes.register('textBlock', {});
      entry.moveContentElement = jest.fn();
      const scrollHandler = jest.fn();
      entry.on('scrollToSection', scrollHandler);

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      onSelect({section: targetSection, part: 'beginning'});

      expect(entry.moveContentElement).toHaveBeenCalledWith(
        {id: 1},
        {at: 'before', id: 2},
        {success: expect.any(Function)}
      );

      entry.moveContentElement.mock.calls[0][2].success();

      expect(scrollHandler).toHaveBeenCalledWith(targetSection, {align: 'nearStart'});
    });

    it('moves content element to end and scrolls on success', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          sections: [{id: 10}, {id: 20}],
          contentElements: [
            {id: 1, sectionId: 10, typeName: 'textBlock'},
            {id: 2, sectionId: 20, typeName: 'textBlock'},
            {id: 3, sectionId: 20, typeName: 'textBlock'}
          ]
        })
      });
      const contentElement = entry.contentElements.get(1);
      const targetSection = entry.sections.get(20);
      editor.contentElementTypes.register('textBlock', {});
      entry.moveContentElement = jest.fn();
      const scrollHandler = jest.fn();
      entry.on('scrollToSection', scrollHandler);

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      onSelect({section: targetSection, part: 'end'});

      expect(entry.moveContentElement).toHaveBeenCalledWith(
        {id: 1},
        {at: 'after', id: 3},
        {success: expect.any(Function)}
      );

      entry.moveContentElement.mock.calls[0][2].success();

      expect(scrollHandler).toHaveBeenCalledWith(targetSection, {align: 'nearEnd'});
    });

    it('calls handleMove instead of moveContentElement if defined', () => {
      const editor = factories.editorApi();
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          sections: [{id: 10}, {id: 20}],
          contentElements: [
            {id: 1, sectionId: 10, typeName: 'textBlock'},
            {id: 2, sectionId: 20, typeName: 'textBlock'}
          ]
        })
      });
      const contentElement = entry.contentElements.get(1);
      const targetSection = entry.sections.get(20);
      const handleMove = jest.fn();
      editor.contentElementTypes.register('textBlock', {handleMove});
      entry.moveContentElement = jest.fn();

      const menuItem = new MoveContentElementMenuItem({}, {
        contentElement,
        entry,
        editor
      });

      menuItem.selected();

      const onSelect = SelectMoveDestinationDialogView.show.mock.calls[0][0].onSelect;
      onSelect({section: targetSection, part: 'beginning'});

      expect(handleMove).toHaveBeenCalledWith(contentElement, {
        at: 'before',
        id: 2
      });
      expect(entry.moveContentElement).not.toHaveBeenCalled();
    });
  });

  describe('DestroyContentElementsMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.destroy_content_elements_menu_item.destroy': 'Delete elements',
      'pageflow_scrolled.editor.destroy_content_elements_menu_item.confirm_destroy':
        'Really delete these elements?'
    });

    function setup() {
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1, typeName: 'textBlock'}, {id: 2, typeName: 'textBlock'}]
        })
      });
      entry.deleteContentElements = jest.fn();

      const items = [{id: 1}, {id: 2}];

      return {entry, items, menuItem: new DestroyContentElementsMenuItem({}, {entry, items})};
    }

    it('has Delete elements label', () => {
      const {menuItem} = setup();

      expect(menuItem.get('label')).toBe('Delete elements');
    });

    it('calls deleteContentElements on entry when confirmed', () => {
      const {entry, items, menuItem} = setup();
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(window.confirm).toHaveBeenCalledWith('Really delete these elements?');
      expect(entry.deleteContentElements).toHaveBeenCalledWith(items);
    });

    it('resets the selection when confirmed', () => {
      const {entry, menuItem} = setup();
      const listener = jest.fn();
      entry.on('resetSelection', listener);
      window.confirm = jest.fn().mockReturnValue(true);

      menuItem.selected();

      expect(listener).toHaveBeenCalled();
    });

    it('does nothing when not confirmed', () => {
      const {entry, menuItem} = setup();
      window.confirm = jest.fn().mockReturnValue(false);

      menuItem.selected();

      expect(entry.deleteContentElements).not.toHaveBeenCalled();
    });
  });

  describe('ExtractContentElementsFragmentMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.extract_content_elements_fragment_menu_item.label':
        'Add to shared fragments',
      'pageflow_scrolled.editor.extract_content_elements_fragment_menu_item.extracting':
        'Adding to shared fragments...',
      'pageflow_scrolled.editor.extract_content_elements_fragment_menu_item.extracted':
        'Added to shared fragments',
      'pageflow_scrolled.editor.extract_content_elements_fragment_menu_item.failed':
        'Could not add elements.',
      'pageflow_scrolled.editor.extract_fragment.load_failed':
      'Could not load libraries.',
    'pageflow_scrolled.editor.extract_content_elements_fragment_menu_item.forbidden':
        'Not allowed.'
    });

    beforeEach(() => {
      jest.spyOn(ExtractFragmentDialogView, 'show').mockImplementation(() => {});
      jest.spyOn(FragmentLibrariesCollection.prototype, 'fetch').mockResolvedValue();
    });

    afterEach(() => jest.restoreAllMocks());

    function createMenuItem(extraction) {
      const entry = factories.entry(ScrolledEntry, {authorizations: {create_fragment_library: true}}, {
        entryTypeSeed: normalizeSeed({
          contentElements: [{id: 1}, {id: 2}]
        })
      });
      entry.extractContentElementsToFragmentLibrary = jest.fn().mockReturnValue(extraction);
      const items = [{id: 1}, {id: 2}];

      return {entry, items, menuItem: new ExtractContentElementsFragmentMenuItem({}, {entry, items})};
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

    it('extracts content elements with submitted name', async () => {
      const {entry, items, menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      submitName('Pull quote');

      expect(entry.extractContentElementsToFragmentLibrary)
        .toHaveBeenCalledWith(items, {title: 'Pull quote'});
    });

    it('does not extract content elements before name is submitted', async () => {
      const {entry, menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();

      expect(entry.extractContentElementsToFragmentLibrary).not.toHaveBeenCalled();
    });

    it('is disabled while extraction is pending', async () => {
      const {menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      submitName('Quote');

      expect(menuItem.get('label')).toBe('Adding to shared fragments...');
      expect(menuItem.get('disabled')).toBe(true);
    });

    it('stays disabled once content elements have been added', async () => {
      const {menuItem} = createMenuItem(Promise.resolve());

      await menuItem.selected();
      await submitName('Quote');

      expect(menuItem.get('label')).toBe('Added to shared fragments');
      expect(menuItem.get('disabled')).toBe(true);
    });

    it('is enabled again and reports error when extraction fails', async () => {
      const {menuItem} = createMenuItem(Promise.reject({status: 500}));
      const errors = [];
      app.on('error', error => errors.push(error.message));

      await menuItem.selected();
      await submitName('Quote');

      expect(menuItem.get('label')).toBe('Add to shared fragments');
      expect(menuItem.get('disabled')).toBe(false);
      expect(errors).toEqual(['Could not add elements.']);
      app.off('error');
    });

    it('shows dialog with libraries and fragment kind', async () => {
      const {menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();

      expect(ExtractFragmentDialogView.show).toHaveBeenCalledWith(expect.objectContaining({
        kind: 'contentElements',
        libraries: expect.any(FragmentLibrariesCollection)
      }));
    });

    it('passes category and library to extraction', async () => {
      const {entry, items, menuItem} = createMenuItem(pendingExtraction());

      await menuItem.selected();
      ExtractFragmentDialogView.show.mock.calls[0][0].onSubmit({
        title: 'Intro', category: 'Intros', libraryId: 5, newLibraryTitle: undefined
      });

      expect(entry.extractContentElementsToFragmentLibrary).toHaveBeenCalledWith(items, {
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
      await submitName('Quote');

      expect(errors).toEqual(['Not allowed.']);
      app.off('error');
    });
  });

  describe('SelectMultipleContentElementsMenuItem', () => {
    useFakeTranslations({
      'pageflow_scrolled.editor.select_multiple_content_elements_menu_item.label':
        'Select multiple'
    });

    it('has Select multiple label', () => {
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({contentElements: [{id: 1}]})
      });
      const contentElement = entry.contentElements.get(1);

      const menuItem = new SelectMultipleContentElementsMenuItem({}, {entry, contentElement});

      expect(menuItem.get('label')).toBe('Select multiple');
    });

    it('starts content element selection when selected', () => {
      const entry = factories.entry(ScrolledEntry, {}, {
        entryTypeSeed: normalizeSeed({contentElements: [{id: 1}]})
      });
      const contentElement = entry.contentElements.get(1);
      const listener = jest.fn();
      entry.on('startContentElementSelection', listener);

      new SelectMultipleContentElementsMenuItem({}, {entry, contentElement}).selected();

      expect(listener).toHaveBeenCalledWith(contentElement);
    });
  });
});
