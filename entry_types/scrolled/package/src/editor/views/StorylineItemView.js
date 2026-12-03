import Backbone from 'backbone';
import Marionette from 'backbone.marionette';
import I18n from 'i18n-js';
import {cssModulesUtils, DropDownButtonView, SortableCollectionView} from 'pageflow/ui';

import {ChapterItemView} from './ChapterItemView';
import {ExcursionBlankSlateView} from './ExcursionBlankSlateView';

import styles from './StorylineItemView.module.css';
import outlineStyles from './outline.module.css';

export const StorylineItemView = Marionette.Layout.extend({
  className: styles.root,

  template: () => `
    <div class="${styles.expandChapters}">
      <p>
        ${I18n.t('pageflow_scrolled.editor.storyline_item.reorder_chapters')}
      </p>

      <button class="${styles.expandChaptersButton}">
        ${I18n.t('pageflow_scrolled.editor.storyline_item.done')}
      </button>
    </div>
    <ul class="${styles.chapters}"></ul>

    <a class="${styles.addChapter}" href="">
    </a>
  `,

  ui: cssModulesUtils.ui(styles, 'chapters', 'addChapter'),

  events: {
    ...cssModulesUtils.events(styles, {
      'click addChapter': function() {
        this.model.addChapter();
      },

      'click expandChaptersButton': function() {
        this.options.viewModel.set('collapsed', false);
      }
    }),
    ...cssModulesUtils.events(outlineStyles, {
      'dragstart chapterLink': function(event) {
        if (!this.options.viewModel.get('collapsed')) {
          event.preventDefault();
          this.options.viewModel.set('collapsed', true);
        }
      }
    })
  },

  onRender() {
    if (this.options.entry.isFragmentLibrary()) {
      this.ui.addChapter.replaceWith(this.subview(this.addFragmentButton()).el);
    }
    else {
      this.ui.addChapter.text(I18n.t(
        this.model.isMain() ?
        'pageflow_scrolled.editor.storyline_item.add_chapter' :
        'pageflow_scrolled.editor.storyline_item.add_excursion'
      ));
    }

    this.sortableCollectionView = new SortableCollectionView({
      el: this.ui.chapters,
      collection: this.model.chapters,
      itemViewConstructor: ChapterItemView,
      itemViewOptions: {
        entry: this.options.entry,
        markedSections: this.options.markedSections
      },
      blankSlateViewConstructor: this.model.isMain() ? null : ExcursionBlankSlateView
    });

    this.subview(this.sortableCollectionView);
    this.sortableCollectionView.disableSorting();

    this.listenTo(this.options.viewModel, 'change:collapsed', (model, collapsed) => {
      this.$el.toggleClass(styles.collapsed, collapsed);

      if (collapsed) {
        this.sortableCollectionView.enableSorting();
      }
      else {
        this.sortableCollectionView.disableSorting();
      }
    });
  },

  addFragmentButton() {
    const storyline = this.model;

    return new DropDownButtonView({
      label: I18n.t('pageflow_scrolled.editor.storyline_item.add_fragment'),
      buttonClassName: styles.addFragment,
      openOnClick: true,
      items: new Backbone.Collection([
        new MenuItem({
          label: I18n.t('pageflow_scrolled.editor.storyline_item.add_sections_fragment')
        }, {
          selected: () => storyline.addChapter()
        }),
        new MenuItem({
          label: I18n.t('pageflow_scrolled.editor.storyline_item.add_content_elements_fragment')
        }, {
          selected: () => storyline.addChapter(
            {configuration: {fragment: {kind: 'contentElements'}}},
            {success: chapter => chapter.addSection({})}
          )
        })
      ])
    });
  }
});

const MenuItem = Backbone.Model.extend({
  initialize(attributes, {selected}) {
    this.selected = selected;
  }
});
