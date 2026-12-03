import React, {useState} from 'react';
import I18n from 'i18n-js';

import {Combobox, ComboboxOption} from './Combobox';

const t = key => I18n.t(`pageflow_scrolled.editor.category_combobox.${key}`);

export function CategoryCombobox({categories, initialValue = '', labelClassName, onChange}) {
  const [value, setValue] = useState(initialValue);
  const [query, setQuery] = useState(null);

  const items = categoryItems(categories, query);

  function select(category) {
    setValue(category);
    setQuery(null);
    onChange(category);
  }

  function handleInputBlur(event) {
    if (query === null || isWithinOptions(event.relatedTarget)) {
      return;
    }

    select(query.trim() ? items[0].category : '');
  }

  function handleInputKeyDown(event) {
    if (event.key === 'Escape') {
      setQuery(null);
    }
  }

  return (
    <Combobox value={value}
              onChange={select}
              label={t('label')}
              labelClassName={labelClassName}
              buttonLabel={t('show_categories')}
              displayValue={category => category}
              onInputChange={event => setQuery(event.target.value)}
              onInputBlur={handleInputBlur}
              onInputKeyDown={handleInputKeyDown}>
      {items.map(({category, isNew}) =>
        <ComboboxOption key={category}
                        value={category}
                        pill={isNew && t('new_category')}>
          {category}
        </ComboboxOption>
      )}
    </Combobox>
  );
}

function isWithinOptions(element) {
  return element instanceof Element && !!element.closest('[role="listbox"]');
}

function categoryItems(categories, query) {
  const trimmedQuery = (query || '').trim();
  const normalizedQuery = trimmedQuery.toLowerCase();

  if (!normalizedQuery) {
    return categories.map(category => ({category}));
  }

  const matches = categories.filter(category =>
    category.toLowerCase().includes(normalizedQuery)
  );
  const exactMatch = matches.find(category => category.toLowerCase() === normalizedQuery);

  return [
    exactMatch ? {category: exactMatch} : {category: trimmedQuery, isNew: true},
    ...matches.filter(category => category !== exactMatch).map(category => ({category}))
  ];
}
