import {EditFragmentDialogView} from 'editor/views/EditFragmentDialogView';
import {FragmentLibrariesCollection} from 'editor/collections/FragmentLibrariesCollection';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import {app} from 'pageflow/editor';
import {renderBackboneView as render, setupGlobals, useFakeTranslations} from 'pageflow/testHelpers';
import {factories, useFakeXhr} from 'support';

import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('EditFragmentDialogView', () => {
  let testContext;

  beforeEach(() => {
    testContext = {};
  });

  useFakeTranslations({
    'pageflow_scrolled.editor.edit_fragment.header': 'Edit fragment',
    'pageflow_scrolled.editor.edit_fragment.name': 'Name',
    'pageflow_scrolled.editor.edit_fragment.save': 'Save',
    'pageflow_scrolled.editor.edit_fragment.cancel': 'Cancel',
    'pageflow_scrolled.editor.edit_fragment.failed': 'Could not save fragment.',
    'pageflow_scrolled.editor.category_combobox.label': 'Category',
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories'
  });

  setupGlobals({
    entry: () => factories.entry(ScrolledEntry, {id: 1})
  });

  useFakeXhr(() => testContext);

  function renderDialog() {
    const libraries = new FragmentLibrariesCollection([{
      id: 3,
      canUpdate: true,
      collections: {
        chapters: [
          {id: 1, permaId: 100, configuration: {title: 'Intro', fragment: {category: 'Intros'}}},
          {id: 2, permaId: 200, configuration: {fragment: {category: 'Outros'}}},
          {
            id: 3, permaId: 300,
            configuration: {fragment: {kind: 'contentElements', category: 'Quotes'}}
          }
        ],
        sections: [],
        contentElements: []
      }
    }]);
    const fragment = libraries.fragments()[0];
    const view = new EditFragmentDialogView({fragment, libraries});

    return {view, libraries, ...render(view)};
  }

  function respond(status) {
    testContext.server.respondWith('PATCH', /fragments/, [status, {}, '']);
    testContext.server.respond();
  }

  it('renders header', () => {
    const {getByRole} = renderDialog();

    expect(getByRole('heading', {name: 'Edit fragment'})).toBeInTheDocument();
  });

  it('prefills name and category of fragment', () => {
    const {getByRole} = renderDialog();

    expect(getByRole('textbox', {name: 'Name'})).toHaveValue('Intro');
    expect(getByRole('combobox')).toHaveValue('Intros');
  });

  it('suggests categories of fragments of same kind', async () => {
    const user = userEvent.setup();
    const {getByRole, getAllByRole} = renderDialog();

    await user.click(getByRole('button', {name: 'Show categories'}));

    expect(getAllByRole('option').map(option => option.textContent))
      .toEqual(['Intros', 'Outros']);
  });

  it('saves trimmed name and category', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog();

    await user.clear(getByRole('textbox', {name: 'Name'}));
    await user.type(getByRole('textbox', {name: 'Name'}), ' Opener ');
    await user.click(getByRole('button', {name: 'Show categories'}));
    await user.click(getByRole('option', {name: 'Outros'}));
    await user.click(getByRole('button', {name: 'Save'}));

    expect(JSON.parse(testContext.requests[0].requestBody))
      .toEqual({title: 'Opener', category: 'Outros'});
  });

  it('saves name when enter is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog();

    await user.type(getByRole('textbox', {name: 'Name'}), ' video{Enter}');

    expect(JSON.parse(testContext.requests[0].requestBody))
      .toEqual({title: 'Intro video', category: 'Intros'});
  });

  it('closes once saved', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderDialog();

    await user.click(getByRole('button', {name: 'Save'}));
    respond(204);
    await new Promise(resolve => setTimeout(resolve));

    expect(view.isClosed).toBe(true);
  });

  it('disables save button while saving', async () => {
    const user = userEvent.setup();
    const {getByRole} = renderDialog();

    await user.click(getByRole('button', {name: 'Save'}));

    expect(getByRole('button', {name: 'Save'})).toBeDisabled();
  });

  it('stays open and reports error if saving fails', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderDialog();
    const errors = [];

    app.on('error', error => errors.push(error.message));
    await user.click(getByRole('button', {name: 'Save'}));
    respond(500);
    await new Promise(resolve => setTimeout(resolve));
    app.off('error');

    expect(view.isClosed).toBeFalsy();
    expect(getByRole('button', {name: 'Save'})).toBeEnabled();
    expect(errors).toEqual(['Could not save fragment.']);
  });

  it('does not save when cancelled', async () => {
    const user = userEvent.setup();
    const {view, getByRole} = renderDialog();

    await user.click(getByRole('button', {name: 'Cancel'}));

    expect(testContext.requests).toHaveLength(0);
    expect(view.isClosed).toBe(true);
  });
});
