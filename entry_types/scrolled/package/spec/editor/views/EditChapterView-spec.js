import {EditChapterView} from 'editor/views/EditChapterView';

import {
  ConfigurationEditor,
  renderBackboneView,
  useFakeFeatures,
  useFakeTranslations
} from 'pageflow/testHelpers';
import {useEditorGlobals} from 'support';

import {within} from '@testing-library/react';
import userEvent from '@testing-library/user-event';

describe('EditChapterView', () => {
  const {createEntry} = useEditorGlobals();

  useFakeTranslations({
    'pageflow_scrolled.editor.edit_chapter.tabs.chapter': 'Chapter',
    'pageflow_scrolled.editor.edit_chapter.tabs.excursion': 'Excursion',
    'pageflow_scrolled.editor.edit_chapter.tabs.fragment': 'Fragment',
    'pageflow_scrolled.editor.edit_fragment_chapter.attributes.title.label': 'Name',
    'pageflow_scrolled.editor.edit_fragment_chapter.attributes.fragment.label': 'Category',
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories',
    'pageflow_scrolled.editor.destroy_fragment_menu_item.destroy': 'Delete fragment',
    'pageflow_scrolled.editor.destroy_fragment_menu_item.confirm_destroy': 'Really delete fragment?'
  });

  it('uses chapter tab for main storyline chapters', () => {
    const entry = createEntry({
      storylines: [
        {id: 100, role: 'main'}
      ],
      chapters: [
        {id: 1, storylineId: 100}
      ]
    });

    const view = new EditChapterView({
      model: entry.chapters.get(1),
      entry
    });

    view.render();
    const configurationEditor = ConfigurationEditor.find(view);

    expect(configurationEditor.tabNames()).toContain('chapter');
    expect(configurationEditor.tabNames()).not.toContain('excursion');
  });

  it('uses excursion tab for excursion chapters', () => {
    const entry = createEntry({
      storylines: [
        {id: 100, role: 'main'},
        {id: 200}
      ],
      chapters: [
        {id: 1, storylineId: 100},
        {id: 2, storylineId: 200}
      ]
    });

    const view = new EditChapterView({
      model: entry.chapters.get(2),
      entry
    });

    view.render();
    const configurationEditor = ConfigurationEditor.find(view);

    expect(configurationEditor.tabNames()).toContain('excursion');
    expect(configurationEditor.tabNames()).not.toContain('chapter');
  });

  describe('in fragment library', () => {
    useFakeFeatures('editor', ['fragments']);

    function createLibrary({fragmentKind, fragmentLibraries = []} = {}) {
      return createEntry({
        entryAttributes: {fragment_library: 'shared'},
        storylines: [{id: 100, role: 'main'}],
        chapters: [
          {id: 1, storylineId: 100, configuration: {fragment: {kind: fragmentKind}}}
        ],
        fragmentLibraries
      });
    }

    function renderView(options) {
      const entry = createLibrary(options);
      const view = new EditChapterView({model: entry.chapters.get(1), entry});

      view.render();

      return view;
    }

    it('uses fragment tab', () => {
      const configurationEditor = ConfigurationEditor.find(renderView());

      expect(configurationEditor.tabNames()).toEqual(['fragment']);
    });

    it('offers name and category inputs only', () => {
      const configurationEditor = ConfigurationEditor.find(renderView());

      expect(configurationEditor.inputPropertyNames()).toEqual(['title', 'fragment']);
      expect(configurationEditor.inputLabels()).toEqual(['Name', 'Category']);
    });

    it('loads fragment libraries', () => {
      const view = renderView();

      expect(view.options.entry.fragmentLibraries.load).toHaveBeenCalled();
    });

    it('suggests categories of fragments of same kind across libraries', async () => {
      const user = userEvent.setup();
      const entry = createLibrary({
        fragmentKind: 'contentElements',
        fragmentLibraries: [{
          id: 3,
          fragments: [{kind: 'contentElements', category: 'Quotes'}, {category: 'Intros'}]
        }]
      });
      const {getByRole} = renderBackboneView(
        new EditChapterView({model: entry.chapters.get(1), entry})
      );

      await user.click(getByRole('button', {name: 'Show categories'}));

      expect(within(getByRole('listbox')).getAllByRole('option')
        .map(option => option.textContent)).toEqual(['Quotes']);
    });

    it('offers only delete fragment action without separator', () => {
      const view = renderView();

      expect(view.getActionsMenuItems().map(item => item.attributes)).toEqual([
        expect.objectContaining({
          label: 'Delete fragment',
          confirmMessage: 'Really delete fragment?'
        })
      ]);
      expect(view.getActionsMenuItems()[0].get('separated')).toBeFalsy();
    });
  });

  describe('in fragment library without fragments feature', () => {
    it('does not load fragment libraries', () => {
      const entry = createEntry({
        entryAttributes: {fragment_library: 'shared'},
        storylines: [{id: 100, role: 'main'}],
        chapters: [{id: 1, storylineId: 100, configuration: {}}]
      });
      jest.spyOn(entry.fragmentLibraries, 'load');

      new EditChapterView({model: entry.chapters.get(1), entry}).render();

      expect(entry.fragmentLibraries.load).not.toHaveBeenCalled();
    });
  });
});

