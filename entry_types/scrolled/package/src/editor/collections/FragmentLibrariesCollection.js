import Backbone from 'backbone';

import {entryTypeEditorControllerUrls} from 'pageflow/editor';

import {FragmentLibrary} from '../models/FragmentLibrary';
import {compareCategories} from './FragmentsCollection';

export const FragmentLibrariesCollection = Backbone.Collection.extend({
  mixins: [entryTypeEditorControllerUrls.forCollection({resources: 'fragment_libraries'})],

  model: FragmentLibrary,

  fragments({kind, libraryId} = {}) {
    return this.models
      .filter(library => libraryId === undefined || library.id === libraryId)
      .flatMap(library => library.fragments.models)
      .filter(fragment => !kind || fragment.get('kind') === kind);
  },

  categories({kind} = {}) {
    return [
      ...new Set(this.fragments({kind})
        .map(fragment => fragment.get('category'))
        .filter(Boolean))
    ].sort(compareCategories);
  }
});
