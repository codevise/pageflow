import React from 'react';
import ReactDOM from 'react-dom';
import Marionette from 'backbone.marionette';
import {inputView, cssModulesUtils} from 'pageflow/ui';

import {CategoryCombobox} from '../CategoryCombobox';

import styles from './CategoryInputView.module.css';

export const CategoryInputView = Marionette.ItemView.extend({
  mixins: [inputView],

  template: () => `
    <label>
      <span class="name"></span>
      <span class="inline_help"></span>
    </label>
    <div class="${styles.container}"></div>
  `,

  ui: cssModulesUtils.ui(styles, 'container'),

  initialize() {
    this.listenTo(this.options.libraries, 'sync', this.renderCombobox);
  },

  onRender() {
    this.renderCombobox();
  },

  updateDisabled() {
    this.renderCombobox();
  },

  onClose() {
    ReactDOM.unmountComponentAtNode(this.ui.container[0]);
  },

  renderCombobox() {
    ReactDOM.render(
      <CategoryCombobox categories={this.options.libraries.categories({kind: this.options.kind})}
                        initialValue={this.value() || ''}
                        disabled={this.isDisabled()}
                        onChange={category => this.save(category)} />,
      this.ui.container[0]
    );
  },

  value() {
    return this.model.get(this.options.propertyName);
  },

  save(category) {
    if (category) {
      this.model.set(this.options.propertyName, category);
    }
    else {
      this.model.unset(this.options.propertyName);
    }
  }
});
