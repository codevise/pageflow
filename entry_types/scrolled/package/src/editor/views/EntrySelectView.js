import React, {useState} from 'react';
import ReactDOM from 'react-dom';
import Marionette from 'backbone.marionette';
import I18n from 'i18n-js';

import {Combobox, ComboboxOption} from './Combobox';

export const EntrySelectView = Marionette.ItemView.extend({
  template: () => '',

  collectionEvents: {
    'add remove reset sync': 'renderCombobox'
  },

  initialize() {
    this.selectedEntryId = this.options.selectedEntryId;
  },

  onRender() {
    this.renderCombobox();
  },

  onClose() {
    ReactDOM.unmountComponentAtNode(this.el);
  },

  renderCombobox() {
    ReactDOM.render(
      <EntryCombobox entries={this.collection.toArray()}
                     label={this.options.label}
                     selectedEntry={this.collection.get(this.selectedEntryId) || null}
                     onSelect={entry => this.handleSelect(entry)} />,
      this.el
    );
  },

  handleSelect(entry) {
    this.selectedEntryId = entry?.id;
    this.renderCombobox();
    this.options.onSelect(entry);
  }
});

function EntryCombobox({entries, label, selectedEntry, onSelect}) {
  const [query, setQuery] = useState('');

  const normalizedQuery = query.toLowerCase();
  const filteredEntries = entries.filter(entry =>
    entry.get('title').toLowerCase().includes(normalizedQuery)
  );

  function handleChange(entry) {
    setQuery('');
    onSelect(entry);
  }

  return (
    <Combobox value={selectedEntry}
              onChange={handleChange}
              nullable
              label={label}
              placeholder={I18n.t('pageflow_scrolled.editor.entry_select.placeholder')}
              buttonLabel={I18n.t('pageflow_scrolled.editor.entry_select.show_entries')}
              noMatchesText={I18n.t('pageflow_scrolled.editor.entry_select.no_matches')}
              displayValue={entry => entry ? entry.get('title') : ''}
              onInputChange={event => setQuery(event.target.value)}>
      {filteredEntries.map(entry =>
        <ComboboxOption key={entry.id}
                        value={entry}
                        pill={publicationStateLabel(entry.get('publicationState'))}>
          {entry.get('title')}
        </ComboboxOption>
      )}
    </Combobox>
  );
}

function publicationStateLabel(publicationState) {
  const label = pillLabels[publicationState];
  return label && I18n.t(`pageflow_scrolled.editor.entry_select.${label}`);
}

const pillLabels = {
  not_published: 'not_published',
  published_with_password_protection: 'password_protected'
};
