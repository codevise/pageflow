import Backbone from 'backbone';

import {FragmentCategoryInputView} from 'editor/views/inputs/FragmentCategoryInputView';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import {
  renderBackboneView as render,
  setupGlobals,
  useFakeTranslations
} from 'pageflow/testHelpers';
import {factories} from 'support';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('FragmentCategoryInputView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories'
  });

  setupGlobals({
    entry: () => factories.entry(ScrolledEntry, {id: 1})
  });

  function renderInput({fragment} = {}) {
    const model = new Backbone.Model({fragment});
    const view = new FragmentCategoryInputView({
      model,
      propertyName: 'fragment',
      label: 'Category',
      libraries: factories.fragmentLibraries()
    });

    return {model, ...render(view)};
  }

  it('displays category of fragment', () => {
    const {getByRole} = renderInput({fragment: {category: 'Intros'}});

    expect(getByRole('combobox')).toHaveValue('Intros');
  });

  it('stores selected category and keeps kind', async () => {
    const user = userEvent.setup();
    const {model, getByRole} = renderInput({fragment: {kind: 'contentElements'}});

    await user.type(getByRole('combobox'), 'Quotes{Enter}');

    expect(model.get('fragment')).toEqual({kind: 'contentElements', category: 'Quotes'});
  });

  it('removes category when input is emptied', async () => {
    const user = userEvent.setup();
    const {model, getByRole} = renderInput({
      fragment: {kind: 'contentElements', category: 'Quotes'}
    });

    await user.clear(getByRole('combobox'));
    await user.click(document.body);

    expect(model.get('fragment')).toEqual({kind: 'contentElements'});
  });
});
