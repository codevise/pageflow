import Backbone from 'backbone';
import I18n from 'i18n-js';
import {app} from 'pageflow/editor';

import {FragmentLibrariesCollection} from '../collections/FragmentLibrariesCollection';
import {ExtractFragmentDialogView} from '../views/ExtractFragmentDialogView';

export const ExtractFragmentMenuItem = Backbone.Model.extend({
  initialize() {
    this.update('label', {disabled: false});
  },

  selected() {
    const libraries = new FragmentLibrariesCollection();

    return Promise.resolve(libraries.fetch()).then(
      () => ExtractFragmentDialogView.show({
        libraries,
        kind: this.fragmentKind,
        onSubmit: options => this.extract(options)
      }),
      () => app.trigger('error', {
        message: I18n.t('pageflow_scrolled.editor.extract_fragment.load_failed')
      })
    );
  },

  extract(options) {
    this.trigger('extract');
    this.update('extracting', {disabled: true});

    return this.extractToFragmentLibrary(options).then(
      () => this.update('extracted', {disabled: true}),
      ({status}) => {
        this.update('label', {disabled: false});
        this.reportError(status);
      }
    );
  },

  reportError(status) {
    app.trigger('error', {
      message: I18n.t(`${this.translationKeyPrefix}.${status === 403 ? 'forbidden' : 'failed'}`)
    });
  },

  update(labelKey, {disabled}) {
    this.set({
      label: I18n.t(`${this.translationKeyPrefix}.${labelKey}`),
      disabled
    });
  }
});
