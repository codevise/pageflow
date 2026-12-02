import React from 'react';
import ReactDOM from 'react-dom';
import I18n from 'i18n-js';
import Marionette from 'backbone.marionette';

import {app} from 'pageflow/editor';
import {cssModulesUtils} from 'pageflow/ui';

import {CategoryCombobox} from './CategoryCombobox';
import {dialogView} from './mixins/dialogView';
import dialogViewStyles from './mixins/dialogView.module.css';
import styles from './EditFragmentDialogView.module.css';

const t = key => I18n.t(`pageflow_scrolled.editor.edit_fragment.${key}`);

export const EditFragmentDialogView = Marionette.ItemView.extend({
  template: () => `
    <div class="${dialogViewStyles.backdrop}">
      <form class="editor ${dialogViewStyles.box} ${styles.form}">
        <h1 class="${dialogViewStyles.header}">${t('header')}</h1>

        <label class="${styles.field}">
          <span class="${styles.label}">${t('name')}</span>
          <input type="text" class="${styles.input}">
        </label>

        <div class="${styles.field} ${styles.categoryField}"></div>

        <div class="${dialogViewStyles.footer}">
          <button type="submit" class="${styles.submit}">${t('save')}</button>
          <button type="button" class="${dialogViewStyles.close}">${t('cancel')}</button>
        </div>
      </form>
    </div>
  `,

  ui: cssModulesUtils.ui(styles, 'input', 'categoryField', 'submit'),

  mixins: [dialogView],

  events: cssModulesUtils.events(styles, {
    'submit form': 'submit'
  }),

  onRender() {
    const {fragment, libraries} = this.options;

    this.ui.input.val(fragment.get('title') || '');
    this.category = fragment.get('category') || '';

    ReactDOM.render(
      <CategoryCombobox categories={libraries.categories({kind: fragment.get('kind')})}
                        initialValue={this.category}
                        labelClassName={styles.label}
                        onChange={category => this.category = category} />,
      this.ui.categoryField[0]
    );
  },

  onClose() {
    ReactDOM.unmountComponentAtNode(this.ui.categoryField[0]);
  },

  onShow() {
    this.ui.input.focus().select();
  },

  submit(event) {
    event.preventDefault();
    this.ui.submit.prop('disabled', true);

    Promise.resolve(this.options.fragment.save({
      title: this.ui.input.val().trim(),
      category: this.category.trim()
    }, {patch: true, wait: true})).then(
      () => this.close(),
      () => {
        this.ui.submit.prop('disabled', false);
        app.trigger('error', {message: t('failed')});
      }
    );
  }
});

EditFragmentDialogView.show = function(options) {
  const view = new EditFragmentDialogView(options);

  app.dialogRegion.$el.append(view.render().el);
  view.onShow();
};
