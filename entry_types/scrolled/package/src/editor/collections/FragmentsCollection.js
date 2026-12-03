import Backbone from 'backbone';

import {Fragment} from '../models/Fragment';

export const FragmentsCollection = Backbone.Collection.extend({
  model: Fragment
});

export function groupedByCategory(fragments) {
  const groups = new Map();

  fragments.forEach(fragment => {
    const category = fragment.get('category') || null;

    if (!groups.has(category)) {
      groups.set(category, []);
    }

    groups.get(category).push(fragment);
  });

  return [...groups.entries()]
    .sort(([a], [b]) => compareCategories(a, b))
    .map(([category, fragments]) => ({category, fragments}));
}

export function compareCategories(a, b) {
  if (a === null || b === null) {
    return (a === null) - (b === null);
  }

  return a.localeCompare(b, undefined, {sensitivity: 'base'});
}
