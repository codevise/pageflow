import {ExtractFragmentDialogView} from 'editor/views/ExtractFragmentDialogView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

import {useFakeTranslations, renderBackboneView as render} from 'pageflow/testHelpers';

import {fireEvent, within} from '@testing-library/dom';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('ExtractFragmentDialogView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.extract_fragment.header': 'Add to fragment library',
    'pageflow_scrolled.editor.extract_fragment.name': 'Name',
    'pageflow_scrolled.editor.extract_fragment.category': 'Category',
    'pageflow_scrolled.editor.extract_fragment.library': 'Library',
    'pageflow_scrolled.editor.extract_fragment.new_category': 'Create category',
    'pageflow_scrolled.editor.extract_fragment.new_library': 'New library...',
    'pageflow_scrolled.editor.extract_fragment.new_library_title': 'Name of new library',
    'pageflow_scrolled.editor.extract_fragment.submit': 'Add',
    'pageflow_scrolled.editor.extract_fragment.cancel': 'Cancel',
    'pageflow_scrolled.editor.extract_fragment.shared_hint': 'Fragments are shared.',
    'pageflow_scrolled.editor.extract_fragment.show_categories': 'Show categories'
  });

  beforeEach(() => window.localStorage.clear());

  function library(attributes, chapters = []) {
    return {
      canUpdate: true,
      ...attributes,
      collections: {chapters, sections: [], contentElements: []}
    };
  }

  function renderDialog({
    title = 'Intro',
    kind = 'sections',
    libraries = [library({id: 3, title: 'Shared fragments'})],
    onSubmit = jest.fn()
  } = {}) {
    const view = new ExtractFragmentDialogView({
      title,
      kind,
      libraries: new FragmentLibrariesCollection(libraries),
      onSubmit
    });

    return {view, onSubmit, ...render(view)};
  }

  function librariesWithCategories(...categories) {
    return [
      library({id: 3}, categories.map((category, index) => ({
        id: index + 1, permaId: (index + 1) * 100, configuration: {fragment: {category}}
      })))
    ];
  }

  function suggestedCategories(getByRole) {
    return within(getByRole('listbox')).getAllByRole('option').map(option => option.textContent);
  }

  it('renders header', () => {
    const {getByRole} = renderDialog();

    expect(getByRole('heading', {name: 'Add to fragment library'})).toBeTruthy();
  });

  it('explains that fragments are shared', () => {
    const {getByText} = renderDialog();

    expect(getByText('Fragments are shared.')).toBeTruthy();
  });

  it('prefills name with given title', () => {
    const {getByRole} = renderDialog({title: 'Intro'});

    expect(getByRole('textbox', {name: 'Name'}).value).toEqual('Intro');
  });

  it('submits entered name when add button is clicked', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.clear(getByRole('textbox', {name: 'Name'}));
    await user.type(getByRole('textbox', {name: 'Name'}), ' Opening with video ');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({title: 'Opening with video'}));
  });

  it('submits name when enter is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.type(getByRole('textbox', {name: 'Name'}), ' video{Enter}');

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({title: 'Intro video'}));
  });

  it('submits entered category', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.type(getByRole('combobox', {name: 'Category'}), ' Intros ');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Intros'}));
  });

  it('suggests categories of fragments of same kind', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({
      kind: 'contentElements',
      libraries: [
        library({id: 3}, [
          {id: 1, permaId: 100, configuration: {fragment: {category: 'Intros'}}},
          {
            id: 2, permaId: 200,
            configuration: {fragment: {kind: 'contentElements', category: 'Quotes'}}
          }
        ])
      ]
    });

    await user.click(getByRole('button', {name: 'Category Show categories'}));

    expect(suggestedCategories(getByRole)).toEqual(['Quotes']);
  });

  it('filters suggested categories by typed text', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({
      libraries: [
        library({id: 3}, [
          {id: 1, permaId: 100, configuration: {fragment: {category: 'Intros'}}},
          {id: 2, permaId: 200, configuration: {fragment: {category: 'Outros'}}}
        ])
      ]
    });

    await user.type(getByRole('combobox', {name: 'Category'}), 'int');

    expect(suggestedCategories(getByRole)).toEqual(['intCreate category', 'Intros']);
  });

  it('suggests existing category instead of new one if typed text matches', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'intros');

    expect(suggestedCategories(getByRole)).toEqual(['Intros']);
  });

  it('selects first suggestion when enter is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'intros{Enter}');

    expect(getByRole('combobox', {name: 'Category'})).toHaveValue('Intros');
  });

  it('submits new category typed before enter is pressed twice', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'Teaser{Enter}{Enter}');

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Teaser'}));
  });

  it('submits category typed without suggestions when enter is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.type(getByRole('combobox', {name: 'Category'}), 'Teaser{Enter}{Enter}');

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Teaser'}));
  });

  it('submits suggestion clicked while typing', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({libraries: librariesWithCategories('Outros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'tros');
    await user.click(getByRole('option', {name: 'Outros'}));
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Outros'}));
  });

  it('keeps suggestions while focus moves to clicked suggestion', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({libraries: librariesWithCategories('Outros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'tros');
    fireEvent.blur(getByRole('combobox', {name: 'Category'}),
                   {relatedTarget: getByRole('option', {name: 'Outros'})});

    expect(suggestedCategories(getByRole)).toEqual(['trosCreate category', 'Outros']);
  });

  it('keeps typed category when input loses focus', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), ' Outros ');
    await user.click(getByRole('heading'));

    expect(getByRole('combobox', {name: 'Category'})).toHaveValue('Outros');
  });

  it('submits existing category if typed text matches', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'intros');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Intros'}));
  });

  it('suggests all categories when reopened after typing', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog({libraries: librariesWithCategories('Intros', 'Outros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'Out');
    await user.click(getByRole('heading'));
    await user.click(getByRole('button', {name: 'Category Show categories'}));

    expect(suggestedCategories(getByRole)).toEqual(['Intros', 'Outros']);
  });

  it('discards typed text when escape is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.type(getByRole('combobox', {name: 'Category'}), 'Outros{Escape}');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: ''}));
  });

  it('clears category when input is emptied', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({libraries: librariesWithCategories('Intros')});

    await user.type(getByRole('combobox', {name: 'Category'}), 'Intros');
    await user.click(getByRole('heading'));
    await user.clear(getByRole('combobox', {name: 'Category'}));
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: ''}));
  });

  it('submits selected category', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({
      libraries: [
        library({id: 3}, [
          {id: 1, permaId: 100, configuration: {fragment: {category: 'Intros'}}}
        ])
      ]
    });

    await user.click(getByRole('button', {name: 'Category Show categories'}));
    await user.click(getByRole('option', {name: 'Intros'}));
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({category: 'Intros'}));
  });

  it('offers libraries user may update and new library option', () => {
    const {getByRole} = renderDialog({
      libraries: [
        library({id: 3, title: 'Shared fragments'}),
        library({id: 4, title: 'Read only', canUpdate: false}),
        library({id: 5, title: 'Election'})
      ]
    });

    expect([...getByRole('combobox', {name: 'Library'}).options].map(option => option.text))
      .toEqual(['Shared fragments', 'Election', 'New library...']);
  });

  it('preselects first library and submits its id', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({
      libraries: [library({id: 3, title: 'Shared'}), library({id: 5, title: 'Election'})]
    });

    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({libraryId: 3}));
  });

  it('offers unpersisted default library and submits without library id', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog({
      libraries: [library({id: null, title: 'Shared fragments'})]
    });

    expect(getByRole('combobox', {name: 'Library'}).selectedOptions[0].text)
      .toEqual('Shared fragments');

    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({libraryId: undefined,
                                                                   newLibraryTitle: undefined}));
  });

  it('submits selected library and remembers it', async () => {
    const user = userEvent.setup();
    const libraries = [library({id: 3, title: 'Shared'}), library({id: 5, title: 'Election'})];
    const {getByRole, onSubmit} = renderDialog({libraries});

    await user.selectOptions(getByRole('combobox', {name: 'Library'}), 'Election');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({libraryId: 5}));

    const {getByRole: getByRoleInNextDialog} = renderDialog({libraries});

    expect(getByRoleInNextDialog('combobox', {name: 'Library'}).selectedOptions[0].text)
      .toEqual('Election');
  });

  it('hides new library name until new library option is selected', async () => {
    const user = userEvent.setup();
    const {getByRole, queryByRole} = renderDialog();

    expect(queryByRole('textbox', {name: 'Name of new library'})).toBeNull();

    await user.selectOptions(getByRole('combobox', {name: 'Library'}), 'New library...');

    expect(getByRole('textbox', {name: 'Name of new library'})).toBeTruthy();
  });

  it('submits title of new library', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.selectOptions(getByRole('combobox', {name: 'Library'}), 'New library...');
    await user.type(getByRole('textbox', {name: 'Name of new library'}), ' Election ');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).toHaveBeenCalledWith(expect.objectContaining({
      libraryId: undefined,
      newLibraryTitle: 'Election'
    }));
  });

  it('does not submit new library without name', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.selectOptions(getByRole('combobox', {name: 'Library'}), 'New library...');
    await user.click(getByRole('button', {name: 'Add'}));

    expect(onSubmit).not.toHaveBeenCalled();
  });

  it('closes after submitting', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderDialog();
    const close = jest.spyOn(view, 'close');

    await user.click(getByRole('button', {name: 'Add'}));

    expect(close).toHaveBeenCalled();
  });

  it('does not submit when cancelled', async () => {
    const user = userEvent.setup();
    const {getByRole, onSubmit} = renderDialog();

    await user.click(getByRole('button', {name: 'Cancel'}));

    expect(onSubmit).not.toHaveBeenCalled();
  });
});
