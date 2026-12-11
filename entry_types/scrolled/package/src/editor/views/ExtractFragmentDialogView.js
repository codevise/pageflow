import Backbone from 'backbone';
import I18n from 'i18n-js';
import Marionette from 'backbone.marionette';

import {app, getLocalStorage} from 'pageflow/editor';
import {cssModulesUtils, SelectInputView, TextInputView} from 'pageflow/ui';

import {CategoryInputView} from './inputs/CategoryInputView';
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

        <div class="${styles.fields}"></div>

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

  ui: cssModulesUtils.ui(styles, 'fields'),

  mixins: [dialogView],

  events: cssModulesUtils.events(styles, {
    'submit form': 'submit'
  }),

  onRender() {
    const libraries = this.updatableLibraries();

    this.draft = new Backbone.Model({
      title: this.options.title || '',
      library: this.initialLibraryValue(libraries)
    });

    this.nameInputView = new TextInputView({
      model: this.draft,
      propertyName: 'title',
      label: t('name')
    });

    this.newLibraryTitleInputView = new TextInputView({
      model: this.draft,
      propertyName: 'newLibraryTitle',
      label: t('new_library_title'),
      visibleBinding: 'library',
      visibleBindingValue: newLibraryValue
    });

    this.appendSubview(this.nameInputView, {to: this.ui.fields});

    this.appendSubview(new CategoryInputView({
      model: this.draft,
      propertyName: 'category',
      label: I18n.t('pageflow_scrolled.editor.category_combobox.label'),
      libraries: this.options.libraries,
      kind: this.options.kind
    }), {to: this.ui.fields});

    this.appendSubview(new SelectInputView({
      model: this.draft,
      propertyName: 'library',
      label: t('library'),
      values: [
        ...libraries.map(libraryValue),
        ...(this.options.canCreateLibrary ? [newLibraryValue] : [])
      ],
      texts: [
        ...libraries.map(library => library.get('title')),
        ...(this.options.canCreateLibrary ? [t('new_library')] : [])
      ]
    }), {to: this.ui.fields});

    this.appendSubview(this.newLibraryTitleInputView, {to: this.ui.fields});
  },

  onShow() {
    this.nameInputView.focus({select: true});
  },

  updatableLibraries() {
    return this.options.libraries.filter(library => library.get('canUpdate'));
  },

  initialLibraryValue(libraries) {
    const values = libraries.map(libraryValue);
    const storedValue = getLocalStorage()?.getItem(lastUsedLibraryStorageKey);

    return values.includes(storedValue) ? storedValue : (values[0] ?? newLibraryValue);
  },

  isNewLibrarySelected() {
    return this.draft.get('library') === newLibraryValue;
  },

  submit(event) {
    event.preventDefault();

    const newLibraryTitle = (this.draft.get('newLibraryTitle') || '').trim();

    if (this.isNewLibrarySelected() && !newLibraryTitle) {
      this.newLibraryTitleInputView.focus();
      return;
    }

    this.options.onSubmit({
      title: this.draft.get('title').trim(),
      category: this.draft.get('category') || '',
      ...this.librarySubmitOptions(newLibraryTitle)
    });

    this.close();
  },

  librarySubmitOptions(newLibraryTitle) {
    if (this.isNewLibrarySelected()) {
      return {libraryId: undefined, newLibraryTitle};
    }

    const value = this.draft.get('library');
    getLocalStorage()?.setItem(lastUsedLibraryStorageKey, value);

    return {libraryId: value ? Number(value) : undefined, newLibraryTitle: undefined};
  }
});

function libraryValue(library) {
  return library.id === null || library.id === undefined ? '' : String(library.id);
}

ExtractFragmentDialogView.show = function(options) {
  app.dialogRegion.show(new ExtractFragmentDialogView(options).render());
};
