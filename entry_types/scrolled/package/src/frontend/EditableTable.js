import React from 'react';
import classNames from 'classnames';

import {extensible} from './extensionRegistry';
import {Text} from './Text';
import {utils} from './utils';

import {
  renderLink,
  renderLeaf
} from './EditableText';

import styles from './EditableTable.module.css';
import {usePhoneLayout} from './usePhoneLayout';

const defaultValue = [{
  type: 'row',
  children: [
    {
      type: 'label',
      children: [
        {text: ''}
      ]
    },
    {
      type: 'value',
      children: [
        {text: ''}
      ]
    }
  ],
}];

export const EditableTable = extensible('EditableTable', function EditableTable({
  value, className,
  labelScaleCategory = 'body',
  valueScaleCategory = 'body',
  typographySize,
  stackedInPhoneLayout = false
}) {
  const phoneLayout = usePhoneLayout();
  const stacked = stackedInPhoneLayout && phoneLayout;

  return (
    <table className={classNames(className, styles.table)}
           data-stacked={stacked ? '' : undefined}>
      <tbody>
        {render(value || defaultValue, {
          labelScaleCategory,
          valueScaleCategory,
          typographySize
        })}
      </tbody>
    </table>
  );
});

function render(children, options) {
  return children.map((element, index) => {
    if (element.type) {
      return createRenderElement(options)({
        attributes: {key: index},
        element,
        children: render(element.children, options),
      });
    }
    else {
      return renderLeaf({
        attributes: {key: index},
        leaf: element,
        children: children.length === 1 &&
                  element.text.trim() === '' ? '\uFEFF' : element.text
      });
    }
  });
}

export function createRenderElement({labelScaleCategory, valueScaleCategory, typographySize}) {
  return function renderElement({
    attributes, children, element
  }) {
    switch (element.type) {
    case 'row':
      return (
        <tr {...attributes}>
          {children}
        </tr>
      );
    case 'link':
      return renderLink({attributes, children, element});
    case 'label':
      return (
        <td {...attributes} {...cellAttributes(element)}>
          <Text scaleCategory={labelScaleCategory} typographySize={typographySize}>
            {children}
          </Text>
        </td>
      );
    default:
      return (
        <td {...attributes} {...cellAttributes(element)}>
          <Text scaleCategory={valueScaleCategory} typographySize={typographySize}>
            {children}
          </Text>
        </td>
      );
    }
  }
}

function cellAttributes(element) {
  return utils.isBlankEditableTextValue([element]) ? {'data-blank': ''} : {};
}
