import React from 'react';
import {useI18n} from '../i18n';

import styles from './NotSupportedMessage.module.css';
import Icon from '../icons/world.svg';

export function NotSupportedMessage() {
  const {t} = useI18n();

  return (
    <div className={styles.container}>
      <div className={styles.icon}>
        <Icon />
      </div>
      <div className={styles.message}>
        {t('pageflow_scrolled.public.panorama_not_supported')}
      </div>
    </div>
  );
}
