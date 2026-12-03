import Backbone from 'backbone';
import I18n from 'i18n-js';
import Marionette from 'backbone.marionette';

import {app} from 'pageflow/editor';
import {cssModulesUtils, TextInputView} from 'pageflow/ui';

import {CategoryInputView} from './inputs/CategoryInputView';
import {dialogView} from './mixins/dialogView';
import dialogViewStyles from './mixins/dialogView.module.css';
import styles from './EditFragmentDialogView.module.css';

const t = key => I18n.t(`pageflow_scrolled.editor.edit_fragment.${key}`);

export const EditFragmentDialogView = Marionette.ItemView.extend({
  template: () => `
    <div class="${dialogViewStyles.backdrop}">
      <form class="editor ${dialogViewStyles.box} ${styles.form}">
        <h1 class="${dialogViewStyles.header}">${t('header')}</h1>

        <div class="${styles.fields}"></div>

        <div class="${dialogViewStyles.footer}">
          <button type="submit" class="${styles.submit}">${t('save')}</button>
          <button type="button" class="${dialogViewStyles.close}">${t('cancel')}</button>
        </div>
      </form>
    </div>
  `,

  ui: cssModulesUtils.ui(styles, 'fields', 'submit'),

  mixins: [dialogView],

  events: cssModulesUtils.events(styles, {
    'submit form': 'submit'
  }),

  onRender() {
    const {fragment, libraries} = this.options;

    this.draft = new Backbone.Model({
      title: fragment.get('title') || '',
      category: fragment.get('category')
    });

    this.nameInputView = new TextInputView({
      model: this.draft,
      propertyName: 'title',
      label: t('name')
    });

    this.appendSubview(this.nameInputView, {to: this.ui.fields});

    this.appendSubview(new CategoryInputView({
      model: this.draft,
      propertyName: 'category',
      label: I18n.t('pageflow_scrolled.editor.category_combobox.label'),
      libraries,
      kind: fragment.get('kind')
    }), {to: this.ui.fields});
  },

  onShow() {
    this.nameInputView.focus({select: true});
  },

  submit(event) {
    event.preventDefault();
    this.ui.submit.prop('disabled', true);

    Promise.resolve(this.options.fragment.save({
      title: this.draft.get('title').trim(),
      category: this.draft.get('category') || ''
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
