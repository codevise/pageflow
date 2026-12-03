import React, {useRef} from 'react';
import classNames from 'classnames';
import {Combobox as HeadlessCombobox} from '@headlessui/react';

import styles from './Combobox.module.css';

export function Combobox({
  label, labelClassName, placeholder, buttonLabel, noMatchesText,
  displayValue, onInputChange, onInputBlur, onInputKeyDown, children, ...props
}) {
  const buttonRef = useRef();
  const hasOptions = React.Children.toArray(children).length > 0;

  return (
    <HeadlessCombobox {...props}>
      {({open}) =>
        <div className={styles.container}>
          {label &&
           <HeadlessCombobox.Label className={labelClassName || styles.label}>
             {label}
           </HeadlessCombobox.Label>}
          <div className={styles.inputWrapper}>
            <HeadlessCombobox.Input className={styles.input}
                                    placeholder={placeholder}
                                    autoComplete="off"
                                    displayValue={displayValue}
                                    onClick={() => !open && buttonRef.current.click()}
                                    onChange={onInputChange}
                                    onBlur={onInputBlur}
                                    onKeyDown={onInputKeyDown} />
            <HeadlessCombobox.Button ref={buttonRef}
                                     className={styles.button}
                                     aria-label={buttonLabel} />
          </div>
          {(hasOptions || noMatchesText) &&
           <HeadlessCombobox.Options className={styles.options}>
             {children}
             {!hasOptions &&
              <div className={styles.noMatches}>{noMatchesText}</div>}
           </HeadlessCombobox.Options>}
        </div>
      }
    </HeadlessCombobox>
  );
}

export function ComboboxOption({value, pill, children}) {
  return (
    <HeadlessCombobox.Option value={value}>
      {({active}) =>
        <div className={classNames(styles.option, {[styles.activeOption]: active})}>
          <span className={styles.title}>{children}</span>
          {pill && <span className={styles.pill}>{pill}</span>}
        </div>
      }
    </HeadlessCombobox.Option>
  );
}
