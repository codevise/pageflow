import React, {useState} from 'react';
import ReactDOM from 'react-dom';
import I18n from 'i18n-js';
import Marionette from 'backbone.marionette';

import {app, getLocalStorage} from 'pageflow/editor';
import {cssModulesUtils} from 'pageflow/ui';

import {Combobox, ComboboxOption} from './Combobox';
import {dialogView} from './mixins/dialogView';
import dialogViewStyles from './mixins/dialogView.module.css';
import styles from './ExtractFragmentDialogView.module.css';

const lastUsedLibraryStorageKey = 'pageflow.scrolled.fragmentLibrary.lastExtractedInto';
const newLibraryValue = 'new';

const t = key => I18n.t(`pageflow_scrolled.editor.extract_fragment.${key}`);

export const ExtractFragmentDialogView = Marionette.ItemView.extend({
  template: () => `
    <div class="${dialogViewStyles.backdrop}">
      <form class="editor ${dialogViewStyles.box} ${styles.form}">
        <h1 class="${dialogViewStyles.header}">${t('header')}</h1>

        <label class="${styles.field}">
          <span class="${styles.label}">${t('name')}</span>
          <input type="text" class="${styles.input}">
        </label>

        <div class="${styles.field} ${styles.categoryField}"></div>

        <label class="${styles.field}">
          <span class="${styles.label}">${t('library')}</span>
          <select class="${styles.librarySelect}"></select>
        </label>

        <label class="${styles.field} ${styles.newLibraryField}" hidden>
          <span class="${styles.label}">${t('new_library_title')}</span>
          <input type="text" class="${styles.newLibraryTitleInput}">
        </label>

        <div class="info_box info ${styles.hint}">
          ${t('shared_hint')}
        </div>

        <div class="${dialogViewStyles.footer}">
          <button type="submit" class="${styles.submit}">${t('submit')}</button>
          <button type="button" class="${dialogViewStyles.close}">${t('cancel')}</button>
        </div>
      </form>
    </div>
  `,

  ui: cssModulesUtils.ui(styles,
                         'input', 'categoryField',
                         'librarySelect', 'newLibraryField', 'newLibraryTitleInput'),

  mixins: [dialogView],

  events: cssModulesUtils.events(styles, {
    'submit form': 'submit',
    'change librarySelect': 'updateNewLibraryField'
  }),

  onRender() {
    this.ui.input.val(this.options.title || '');
    this.category = '';

    ReactDOM.render(
      <CategoryCombobox categories={this.options.libraries.categories({kind: this.options.kind})}
                        onChange={category => this.category = category} />,
      this.ui.categoryField[0]
    );

    this.ui.librarySelect.append([
      ...this.updatableLibraries().map(library =>
        new Option(library.get('title'), libraryValue(library))
      ),
      new Option(t('new_library'), newLibraryValue)
    ]);

    this.ui.librarySelect.val(this.initialLibraryValue());
    this.updateNewLibraryField();
  },

  onClose() {
    ReactDOM.unmountComponentAtNode(this.ui.categoryField[0]);
  },

  onShow() {
    this.ui.input.focus().select();
  },

  updatableLibraries() {
    return this.options.libraries.filter(library => library.get('canUpdate'));
  },

  initialLibraryValue() {
    const values = this.updatableLibraries().map(libraryValue);
    const storedValue = getLocalStorage()?.getItem(lastUsedLibraryStorageKey);

    return values.includes(storedValue) ? storedValue : (values[0] ?? newLibraryValue);
  },

  updateNewLibraryField() {
    this.ui.newLibraryField.prop('hidden', !this.isNewLibrarySelected());
  },

  isNewLibrarySelected() {
    return this.ui.librarySelect.val() === newLibraryValue;
  },

  submit(event) {
    event.preventDefault();

    const newLibraryTitle = this.ui.newLibraryTitleInput.val().trim();

    if (this.isNewLibrarySelected() && !newLibraryTitle) {
      this.ui.newLibraryTitleInput.focus();
      return;
    }

    this.options.onSubmit({
      title: this.ui.input.val().trim(),
      category: this.category.trim(),
      ...this.librarySubmitOptions(newLibraryTitle)
    });

    this.close();
  },

  librarySubmitOptions(newLibraryTitle) {
    if (this.isNewLibrarySelected()) {
      return {libraryId: undefined, newLibraryTitle};
    }

    const value = this.ui.librarySelect.val();
    getLocalStorage()?.setItem(lastUsedLibraryStorageKey, value);

    return {libraryId: value ? Number(value) : undefined, newLibraryTitle: undefined};
  }
});

function CategoryCombobox({categories, onChange}) {
  const [value, setValue] = useState('');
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
              label={t('category')}
              labelClassName={styles.label}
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

function libraryValue(library) {
  return library.id === null || library.id === undefined ? '' : String(library.id);
}

ExtractFragmentDialogView.show = function(options) {
  app.dialogRegion.show(new ExtractFragmentDialogView(options).render());
};
