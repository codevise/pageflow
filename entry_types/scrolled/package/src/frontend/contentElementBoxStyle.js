import styles from './ContentElementBox.module.css';

export function contentElementBoxProps(configuration, {borderRadius, boxShadowClipMargin} = {}) {
  return {
    className: styles.properties,
    style: {
      ...(borderRadius && borderRadius !== 'none' && {
        '--content-element-box-border-radius': `var(--theme-content-element-box-border-radius-${borderRadius})`
      }),
      ...(configuration?.boxShadow && {
        '--content-element-box-shadow': `var(--theme-content-element-box-shadow-${configuration.boxShadow})`
      }),
      ...(boxShadowClipMargin && configuration?.boxShadow && {
        '--content-element-box-shadow-clip-margin-bottom':
          `var(--theme-content-element-box-shadow-clip-margin-bottom-${configuration.boxShadow}, ` +
          'var(--theme-content-element-box-shadow-clip-margin-bottom))'
      }),
      ...(configuration?.outlineColor && {
        '--content-element-box-outline-color': configuration.outlineColor
      })
    }
  };
}
