import React from 'react';

import {CategoryCombobox} from 'editor/views/CategoryCombobox';

import {useFakeTranslations} from 'pageflow/testHelpers';
import {render, fireEvent, within} from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('CategoryCombobox', () => {
  useFakeTranslations({
    'pageflow_scrolled.editor.category_combobox.label': 'Category',
    'pageflow_scrolled.editor.category_combobox.new_category': 'Create category',
    'pageflow_scrolled.editor.category_combobox.show_categories': 'Show categories'
  });

  function renderCombobox({categories = [], initialValue, onChange = jest.fn()} = {}) {
    const result = render(
      <div>
        <button>Outside</button>
        <CategoryCombobox categories={categories}
                          initialValue={initialValue}
                          onChange={onChange} />
      </div>
    );

    return {
      ...result,
      onChange,
      input: result.getByRole('combobox', {name: 'Category'}),
      suggestions: () =>
        within(result.getByRole('listbox')).getAllByRole('option')
          .map(option => option.textContent)
    };
  }

  it('displays initial value', () => {
    const {input} = renderCombobox({categories: ['Intros'], initialValue: 'Intros'});

    expect(input).toHaveValue('Intros');
  });

  it('suggests all categories when button is clicked', async () => {
    const user = userEvent.setup();
    const {getByRole, suggestions} = renderCombobox({categories: ['Intros', 'Outros']});

    await user.click(getByRole('button', {name: 'Category Show categories'}));

    expect(suggestions()).toEqual(['Intros', 'Outros']);
  });

  it('filters suggested categories by typed text', async () => {
    const user = userEvent.setup();
    const {input, suggestions} = renderCombobox({categories: ['Intros', 'Outros']});

    await user.type(input, 'int');

    expect(suggestions()).toEqual(['intCreate category', 'Intros']);
  });

  it('suggests existing category instead of new one if typed text matches', async () => {
    const user = userEvent.setup();
    const {input, suggestions} = renderCombobox({categories: ['Intros']});

    await user.type(input, 'intros');

    expect(suggestions()).toEqual(['Intros']);
  });

  it('selects first suggestion when enter is pressed', async () => {
    const user = userEvent.setup();
    const {input, onChange} = renderCombobox({categories: ['Intros']});

    await user.type(input, 'intros{Enter}');

    expect(input).toHaveValue('Intros');
    expect(onChange).toHaveBeenLastCalledWith('Intros');
  });

  it('selects new category when enter is pressed', async () => {
    const user = userEvent.setup();
    const {input, onChange} = renderCombobox({categories: ['Intros']});

    await user.type(input, 'Teaser{Enter}');

    expect(onChange).toHaveBeenLastCalledWith('Teaser');
  });

  it('selects new category when enter is pressed without existing categories', async () => {
    const user = userEvent.setup();
    const {input, onChange} = renderCombobox();

    await user.type(input, 'Teaser{Enter}');

    expect(onChange).toHaveBeenLastCalledWith('Teaser');
  });

  it('selects suggestion clicked while typing', async () => {
    const user = userEvent.setup();
    const {getByRole, input, onChange} = renderCombobox({categories: ['Outros']});

    await user.type(input, 'tros');
    await user.click(getByRole('option', {name: 'Outros'}));

    expect(onChange).toHaveBeenLastCalledWith('Outros');
  });

  it('keeps suggestions while focus moves to clicked suggestion', async () => {
    const user = userEvent.setup();
    const {getByRole, input, suggestions} = renderCombobox({categories: ['Outros']});

    await user.type(input, 'tros');
    fireEvent.blur(input, {relatedTarget: getByRole('option', {name: 'Outros'})});

    expect(suggestions()).toEqual(['trosCreate category', 'Outros']);
  });

  it('keeps trimmed typed category when input loses focus', async () => {
    const user = userEvent.setup();
    const {getByRole, input, onChange} = renderCombobox({categories: ['Intros']});

    await user.type(input, ' Outros ');
    await user.click(getByRole('button', {name: 'Outside'}));

    expect(input).toHaveValue('Outros');
    expect(onChange).toHaveBeenLastCalledWith('Outros');
  });

  it('selects existing category when input loses focus if typed text matches', async () => {
    const user = userEvent.setup();
    const {getByRole, input, onChange} = renderCombobox({categories: ['Intros']});

    await user.type(input, 'intros');
    await user.click(getByRole('button', {name: 'Outside'}));

    expect(onChange).toHaveBeenLastCalledWith('Intros');
  });

  it('suggests all categories when reopened after typing', async () => {
    const user = userEvent.setup();
    const {getByRole, input, suggestions} = renderCombobox({categories: ['Intros', 'Outros']});

    await user.type(input, 'Out');
    await user.click(getByRole('button', {name: 'Outside'}));
    await user.click(getByRole('button', {name: 'Category Show categories'}));

    expect(suggestions()).toEqual(['Intros', 'Outros']);
  });

  it('discards typed text when escape is pressed', async () => {
    const user = userEvent.setup();
    const {getByRole, input, onChange} = renderCombobox({initialValue: 'Intros'});

    await user.type(input, 'Outros{Escape}');
    await user.click(getByRole('button', {name: 'Outside'}));

    expect(input).toHaveValue('Intros');
    expect(onChange).not.toHaveBeenCalled();
  });

  it('clears category when input is emptied', async () => {
    const user = userEvent.setup();
    const {getByRole, input, onChange} = renderCombobox({
      categories: ['Intros'],
      initialValue: 'Intros'
    });

    await user.clear(input);
    await user.click(getByRole('button', {name: 'Outside'}));

    expect(onChange).toHaveBeenLastCalledWith('');
  });
});
