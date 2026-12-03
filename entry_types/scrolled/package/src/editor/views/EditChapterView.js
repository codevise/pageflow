import {EditConfigurationView} from 'pageflow/editor';
import {features} from 'pageflow/frontend';
import {CheckBoxInputView, TextInputView, TextAreaInputView} from 'pageflow/ui';

import {
  CopyPermalinkMenuItem,
  DestroyChapterMenuItem,
  DestroyFragmentMenuItem,
  ToggleExcursionMenuItem
} from '../models/chapterMenuItems';
import {FragmentCategoryInputView} from './inputs/FragmentCategoryInputView';

export const EditChapterView = EditConfigurationView.extend({
  translationKeyPrefix: 'pageflow_scrolled.editor.edit_chapter',

  getActionsMenuItems() {
    if (this.options.entry.isFragmentLibrary()) {
      return [new DestroyFragmentMenuItem({}, {chapter: this.model})];
    }

    return [
      new ToggleExcursionMenuItem({}, {chapter: this.model}),
      new CopyPermalinkMenuItem({}, {entry: this.options.entry, chapter: this.model}),
      new DestroyChapterMenuItem({separated: true}, {chapter: this.model})
    ];
  },

  configure: function(configurationEditor) {
    const chapter = this.model;
    const entry = this.options.entry;

    if (entry.isFragmentLibrary()) {
      if (features.isEnabled('fragments')) {
        entry.fragmentLibraries.load().catch(() => {});
      }

      configurationEditor.tab('fragment', function() {
        const attributeTranslationKeyPrefixes = [
          'pageflow_scrolled.editor.edit_fragment_chapter.attributes'
        ];

        this.input('title', TextInputView, {attributeTranslationKeyPrefixes});
        this.input('fragment', FragmentCategoryInputView, {
          attributeTranslationKeyPrefixes,
          libraries: entry.fragmentLibraries,
          kind: chapter.fragmentKind()
        });
      });

      return;
    }

    configurationEditor.tab(chapter.isExcursion() ? 'excursion' : 'chapter', function() {
      this.input('title', TextInputView);

      if (this.model.parent.storyline.isMain()) {
        this.input('hideInNavigation', CheckBoxInputView);
        this.input('summary', TextAreaInputView, {
          disableLinks: true
        });
      }
      else {
        this.group('ChapterExcursionSettings', {ignoreUndefined: true});
      }
    });
  }
});
