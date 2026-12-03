import React from 'react';

import {Combobox, ComboboxOption} from 'editor/views/Combobox';

import {render} from '@testing-library/react';
import userEvent from '@testing-library/user-event';
import '@testing-library/jest-dom/extend-expect';

describe('Combobox', () => {
  it('renders labeled input with placeholder', () => {
    const {getByRole} = render(
      <Combobox value="" onChange={jest.fn()} label="Category" placeholder="Pick one" />
    );

    expect(getByRole('combobox', {name: 'Category'})).toHaveAttribute('placeholder', 'Pick one');
  });

  it('disables browser autocomplete', () => {
    const {getByRole} = render(
      <Combobox value="" onChange={jest.fn()} label="Category" />
    );

    expect(getByRole('combobox', {name: 'Category'})).toHaveAttribute('autocomplete', 'off');
  });

  it('lists options when button is clicked', async () => {
    const user = userEvent.setup();
    const {getByRole, getAllByRole} = render(
      <Combobox value="" onChange={jest.fn()} buttonLabel="Show">
        <ComboboxOption value="Intros">Intros</ComboboxOption>
        <ComboboxOption value="Quotes">Quotes</ComboboxOption>
      </Combobox>
    );

    await user.click(getByRole('button', {name: 'Show'}));

    expect(getAllByRole('option').map(option => option.textContent))
      .toEqual(['Intros', 'Quotes']);
  });

  it('renders pill next to option text', async () => {
    const user = userEvent.setup();
    const {getByRole} = render(
      <Combobox value="" onChange={jest.fn()} buttonLabel="Show">
        <ComboboxOption value="Intros" pill="New">Intros</ComboboxOption>
      </Combobox>
    );

    await user.click(getByRole('button', {name: 'Show'}));

    expect(getByRole('option')).toHaveTextContent('IntrosNew');
  });

  it('displays no matches text without options', async () => {
    const user = userEvent.setup();
    const {getByRole, getByText} = render(
      <Combobox value="" onChange={jest.fn()} buttonLabel="Show" noMatchesText="Nothing" />
    );

    await user.click(getByRole('button', {name: 'Show'}));

    expect(getByText('Nothing')).toBeInTheDocument();
  });

  it('does not render option list without options and no matches text', async () => {
    const user = userEvent.setup();
    const {getByRole, queryByRole} = render(
      <Combobox value="" onChange={jest.fn()} buttonLabel="Show" />
    );

    await user.click(getByRole('button', {name: 'Show'}));

    expect(queryByRole('listbox')).toBeNull();
  });
});
