import Marionette from 'backbone.marionette';
import {TabsView} from 'pageflow/editor';

export const StorylinesTabsView = Marionette.View.extend({
  initialize() {
    this.listenTo(this.options.entry, 'change:currentExcursionId', this.updateTab);
  },

  render() {
    this.tabsView = new TabsView({
      i18n: 'pageflow_scrolled.editor.storylines_tabs',
      defaultTab: this.options.defaultTab || this.currentTabName()
    });

    this.tabs().forEach(([name, role]) => {
      const storyline = this.options.entry.storylines[role]();

      if (storyline) {
        this.tabsView.tab(name, () =>
          new this.options.itemViewContstuctor({
            model: storyline,
            ...this.options.itemViewOptions
          })
        );
      }
    })

    this.listenTo(this.tabsView, 'change', name => this.trigger('change', name));
    this.appendSubview(this.tabsView);
    return this;
  },

  tabs() {
    if (this.options.entry.isFragmentLibrary()) {
      return [['fragments', 'main']];
    }

    return [['main', 'main'], ['excursions', 'excursions']];
  },

  currentTabName() {
    if (this.options.entry.isFragmentLibrary()) {
      return 'fragments';
    }

    return this.options.entry.isCurrentSectionInExcursion() ? 'excursions' : 'main';
  },

  updateTab() {
    if (this.tabsView) {
      this.tabsView.changeTab(this.currentTabName());
    }
  }
});
