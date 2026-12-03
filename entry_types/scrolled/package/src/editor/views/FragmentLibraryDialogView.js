import I18n from 'i18n-js';
import Backbone from 'backbone';
import Marionette from 'backbone.marionette';

import {app, getLocalStorage} from 'pageflow/editor';
import {cssModulesUtils} from 'pageflow/ui';


import {FragmentListView} from './FragmentListView';
import {FragmentPreviewView} from './FragmentPreviewView';
import {FragmentThumbnailView} from './FragmentThumbnailView';
import {dialogView} from './mixins/dialogView';
import dialogViewStyles from './mixins/dialogView.module.css';
import styles from './FragmentLibraryDialogView.module.css';

const lastUsedStorageKey = 'pageflow.scrolled.fragmentLibrary.lastUsed';

const t = key => I18n.t(`pageflow_scrolled.editor.fragment_library.${key}`);

export const FragmentLibraryDialogView = Marionette.ItemView.extend({
  template: () => `
    <div class="${dialogViewStyles.backdrop}">
      <div class="editor ${dialogViewStyles.box} ${styles.box}">
        <h1 class="${dialogViewStyles.header}">${t('header')}</h1>

        <div class="${styles.body}">
          <div class="${styles.content}">
            <div class="${styles.pane}">
              <div class="${styles.devices}">
                <div class="${styles.preview}"></div>
                <div class="${styles.phonePreview}"></div>
              </div>
            </div>

            <div class="${styles.list}"></div>
          </div>
        </div>

        <div class="${dialogViewStyles.footer}">
          <button class="${styles.insert}">${t('insert')}</button>
          <button class="${dialogViewStyles.close}">${t('cancel')}</button>
        </div>
      </div>
    </div>
  `,

  ui: cssModulesUtils.ui(styles, 'list', 'pane', 'preview', 'phonePreview', 'insert'),

  mixins: [dialogView],

  events: cssModulesUtils.events(styles, {
    'click insert': 'insert'
  }),

  initialize() {
    this.libraries = this.options.entry.fragmentLibraries;
    this.selection = new Backbone.Model();
  },

  onShow() {
    this.listenTo(this.selection, 'change:fragment', (selection, fragment) => {
      const previousFragment = selection.previous('fragment');

      if (previousFragment) {
        this.stopListening(previousFragment);
      }

      if (fragment) {
        this.listenTo(fragment, 'change:collections', this.updatePane);
      }

      this.updatePane();
    });

    this.previews = [
      this.showPreview(this.ui.preview, {}),
      this.showPreview(this.ui.phonePreview, {device: 'phone'})
    ];

    this.updatePane();

    this.libraries.load().then(() => this.renderPanels());
  },

  renderPanels() {
    if (this.isClosed) {
      return;
    }

    const listView = new FragmentListView({
      libraries: this.libraries,
      kind: 'sections',
      listClassName: styles.cards,
      blankSlateText: t('blank_slate'),
      itemViewConstructor: CardView,
      itemViewOptions: {
        entry: this.options.entry,
        selection: this.selection
      }
    });

    this.listenTo(listView, 'filter', this.selectDisplayedFragment);
    this.appendSubview(listView, {to: this.ui.list});
  },

  selectDisplayedFragment(fragments) {
    const selectedId = this.selection.get('fragment')?.id;

    if (fragments.some(fragment => fragment.id === selectedId)) {
      return;
    }

    this.selection.set(
      'fragment',
      fragments.find(fragment => fragment.id === storedValue(lastUsedStorageKey)) ||
      fragments[0] ||
      null
    );
  },

  updatePane() {
    const fragment = this.selection.get('fragment');

    this.ui.insert.prop('disabled', !fragment);
    this.ui.pane.toggleClass(styles.blankPane, !fragment);

    if (fragment) {
      const collections = fragment.seedCollections(this.options.entry.scrolledSeed);
      this.previews.forEach(preview => preview.showCollections(collections));
    }
  },

  showPreview(container, options) {
    const preview = this.subview(new FragmentPreviewView(options));
    container.append(preview.el);
    preview.onShow();

    return preview;
  },

  insert() {
    const fragment = this.selection.get('fragment');

    if (!fragment) {
      return;
    }

    store(lastUsedStorageKey, fragment.id);
    this.options.chapter.insertFragment(fragment);

    this.close();
  }
});

const CardView = Marionette.ItemView.extend({
  tagName: 'li',
  className: styles.card,

  template: () => `
    <span class="${styles.thumbnail}"></span>
    <div class="${styles.titleRow}">
      <button class="${styles.cardButton}">
        <span class="${styles.cardTitle}"></span>
      </button>
      <div class="${styles.menu}"></div>
    </div>
  `,

  ui: cssModulesUtils.ui(styles, 'cardButton', 'thumbnail', 'cardTitle', 'menu'),

  events: cssModulesUtils.events(styles, {
    'click cardButton': function() {
      this.options.selection.set('fragment', this.model);
    }
  }),

  onRender() {
    this.listenTo(this.options.selection, 'change:fragment', this.updateSelected);
    this.updateSelected();

    this.ui.cardTitle.text(this.model.get('title') || t('unnamed'));
    this.appendSubview(new FragmentThumbnailView({
      model: this.model,
      entry: this.options.entry
    }), {to: this.ui.thumbnail});
  },

  updateSelected() {
    this.$el.toggleClass(styles.selectedCard,
                                   this.options.selection.get('fragment')?.id === this.model.id);
  }
});

function storedValue(key) {
  return getLocalStorage()?.getItem(key);
}

function store(key, value) {
  getLocalStorage()?.setItem(key, value);
}

FragmentLibraryDialogView.show = function(options) {
  const view = new FragmentLibraryDialogView(options);
  app.dialogRegion.show(view.render());
  return view;
};
