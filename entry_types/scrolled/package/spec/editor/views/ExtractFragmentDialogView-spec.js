import {ExtractFragmentDialogView} from 'editor/views/ExtractFragmentDialogView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';

import {useFakeTranslations, renderBackboneView as render} from 'pageflow/testHelpers';

import {within} from '@testing-library/dom';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('ExtractFragmentDialogView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.extract_fragment.header': 'Add to fragment library',
    'pageflow_scrolled.editor.extract_fragment.name': 'Name',
    'pageflow_scrolled.editor.extract_fragment.library': 'Library',
    'pageflow_scrolled.editor.extract_fragment.new_library': 'New library...',
    'pageflow_scrolled.editor.extract_fragment.new_library_title': 'Name of new library',
    'pageflow_scrolled.editor.extract_fragment.submit': 'Add',
    'pageflow_scrolled.editor.extract_fragment.cancel': 'Cancel',
    'pageflow_scrolled.editor.extract_fragment.shared_hint': 'Fragments are shared.',
    'pageflow_scrolled.editor.category_combobox.label': 'Category',
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories'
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
    canCreateLibrary = true,
    onSubmit = jest.fn()
  } = {}) {
    const view = new ExtractFragmentDialogView({
      title,
      kind,
      libraries: new FragmentLibrariesCollection(libraries),
      canCreateLibrary,
      onSubmit
    });

    return {view, onSubmit, ...render(view)};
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

    await user.type(getByRole('combobox', {name: ''}), ' Intros ');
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

    await user.click(getByRole('button', {name: 'Show categories'}));

    expect(suggestedCategories(getByRole)).toEqual(['Quotes']);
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

    await user.click(getByRole('button', {name: 'Show categories'}));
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

  it('does not offer new library option if user may not create libraries', () => {
    const {getByRole} = renderDialog({
      libraries: [library({id: 3, title: 'Shared fragments'})],
      canCreateLibrary: false
    });

    expect([...getByRole('combobox', {name: 'Library'}).options].map(option => option.text))
      .toEqual(['Shared fragments']);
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
