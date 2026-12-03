import {CategoryInputView} from 'editor/views/inputs/CategoryInputView';
import {ScrolledEntry} from 'editor/models/ScrolledEntry';

import Backbone from 'backbone';

import {renderBackboneView as render, setupGlobals, useFakeTranslations} from 'pageflow/testHelpers';
import {factories} from 'support';

import {act, within} from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('CategoryInputView', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories',
    'pageflow_scrolled.editor.category_combobox.new_category': 'Create category',
    'some.prefix.category.label': 'Category',
    'some.prefix.category.inline_help': 'Groups fragments'
  });

  setupGlobals({
    entry: () => factories.entry(ScrolledEntry, {id: 1})
  });

  function renderInput({model = new Backbone.Model(),
                        libraries = factories.fragmentLibraries(),
                        ...options} = {}) {
    const view = new CategoryInputView({
      model,
      libraries,
      propertyName: 'category',
      attributeTranslationKeyPrefixes: ['some.prefix'],
      ...options
    });

    const result = render(view);

    return {
      ...result,
      view,
      model,
      libraries,
      input: result.getByRole('combobox'),
      suggestions: () =>
        within(result.getByRole('listbox')).getAllByRole('option')
          .map(option => option.textContent)
    };
  }

  it('renders label from attribute translations', () => {
    const {getByText} = renderInput();

    expect(getByText('Category')).toHaveClass('name');
  });

  it('supports label option', () => {
    const {getByText} = renderInput({label: 'Group'});

    expect(getByText('Group')).toHaveClass('name');
  });

  it('renders inline help', () => {
    const {getByText} = renderInput();

    expect(getByText('Groups fragments')).toHaveClass('inline_help');
  });

  it('displays value of property', () => {
    const {input} = renderInput({model: new Backbone.Model({category: 'Intros'})});

    expect(input).toHaveValue('Intros');
  });

  it('suggests categories of fragments of given kind across libraries', async () => {
    const user = userEvent.setup();
    const {getByRole, suggestions} = renderInput({
      kind: 'sections',
      libraries: factories.fragmentLibraries([
        {
          id: 3,
          fragments: [{category: 'Intros'}, {kind: 'contentElements', category: 'Quotes'}]
        },
        {id: 4, fragments: [{category: 'Outros'}]}
      ])
    });

    await user.click(getByRole('button', {name: 'Show categories'}));

    expect(suggestions()).toEqual(['Intros', 'Outros']);
  });

  it('sets property when category is selected', async () => {
    const user = userEvent.setup();
    const {input, model} = renderInput();

    await user.type(input, 'Teaser{Enter}');

    expect(model.get('category')).toEqual('Teaser');
  });

  it('unsets property when category is cleared', async () => {
    const user = userEvent.setup();
    const {input, model} = renderInput({model: new Backbone.Model({category: 'Intros'})});

    await user.clear(input);
    await user.click(document.body);

    expect(model.has('category')).toEqual(false);
  });

  it('does not load libraries itself', () => {
    const libraries = factories.fragmentLibraries();
    jest.spyOn(libraries, 'load');

    renderInput({libraries});

    expect(libraries.load).not.toHaveBeenCalled();
  });

  it('updates suggestions when libraries sync', async () => {
    const user = userEvent.setup();
    const {getByRole, libraries, suggestions} = renderInput({kind: 'sections'});

    act(() => {
      libraries.set([factories.fragmentLibrary({id: 5, fragments: [{category: 'Teasers'}]})]);
      libraries.trigger('sync');
    });
    await user.click(getByRole('button', {name: 'Show categories'}));

    expect(suggestions()).toEqual(['Teasers']);
  });

  it('disables combobox when disabled option is set', () => {
    const {input} = renderInput({disabled: true});

    expect(input).toBeDisabled();
  });
});
