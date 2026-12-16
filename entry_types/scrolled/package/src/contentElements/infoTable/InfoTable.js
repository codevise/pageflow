import React from 'react';
import classNames from 'classnames';

import {
  EditableTable,
  paletteColor,
  useContentElementConfigurationUpdate,
  useContentElementEditorState,
  useI18n
} from 'pageflow-scrolled/frontend';

import styles from './InfoTable.module.css';

export function InfoTable({configuration, sectionProps}) {
  const {isSelected} = useContentElementEditorState();
  const updateConfiguration = useContentElementConfigurationUpdate();

  const {t} = useI18n({locale: 'ui'});

  return (
    <div style={{'--label-color': paletteColor(configuration.labelColor),
                 '--value-color': paletteColor(configuration.valueColor)}}>
      <EditableTable className={classNames(styles.table,
                                           styles[`labelColumnAlign-${configuration.labelColumnAlign}`],
                                           styles[`valueColumnAlign-${configuration.valueColumnAlign}`],
                                           styles[`singleColumnAlign-${configuration.singleColumnAlign}`],
                                           {[styles.selected]: isSelected,
                                            [styles.center]: sectionProps.layout === 'centerRagged'})}
                     labelScaleCategory="infoTableLabel"
                     valueScaleCategory="infoTableValue"
                     typographySize={configuration.typographySize}
                     labelPlaceholder={t('pageflow_scrolled.inline_editing.type_text')}
                     valuePlaceholder={t('pageflow_scrolled.inline_editing.type_text')}
                     value={configuration.value}
                     stackedInPhoneLayout={configuration.singleColumnInPhoneLayout}
                     onChange={value => updateConfiguration({value})} />
    </div>
  );
}
