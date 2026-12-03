import {CategoryInputView} from './CategoryInputView';

export const FragmentCategoryInputView = CategoryInputView.extend({
  value() {
    return this.fragment().category;
  },

  save(category) {
    const {category: previousCategory, ...fragment} = this.fragment();

    this.model.set(this.options.propertyName,
                   category ? {...fragment, category} : fragment);
  },

  fragment() {
    return this.model.get(this.options.propertyName) || {};
  }
});
