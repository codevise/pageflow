import React from 'react';

import {InfoTable} from 'contentElements/infoTable/InfoTable';
import styles from 'contentElements/infoTable/InfoTable.module.css';
import {renderInContentElement} from 'pageflow-scrolled/testHelpers';
import '@testing-library/jest-dom/extend-expect';

describe('InfoTable', () => {
  it('applies class for configured single column alignment', () => {
    const configuration = {
      singleColumnInPhoneLayout: true,
      singleColumnAlign: 'right',
      value: []
    };

    const {getByRole} = renderInContentElement(
      <InfoTable configuration={configuration} sectionProps={{}} />,
      {seed: {}}
    );

    expect(getByRole('table')).toHaveClass(styles['singleColumnAlign-right']);
  });

  it('applies center ckass in centerRagged layout', () => {
    const configuration = {
      singleColumnInPhoneLayout: true,
      value: []
    };

    const {getByRole} = renderInContentElement(
      <InfoTable configuration={configuration} sectionProps={{layout: 'centerRagged'}} />,
      {seed: {}}
    );

    expect(getByRole('table')).toHaveClass(styles.center);
  });

  it('applies typography size classes to cells', () => {
    const configuration = {
      typographySize: 'lg',
      value: [
        {
          type: 'row',
          children: [
            {type: 'label', children: [{text: 'Name'}]},
            {type: 'value', children: [{text: 'Jane'}]}
          ]
        }
      ]
    };

    const {getByRole} = renderInContentElement(
      <InfoTable configuration={configuration} sectionProps={{}} />,
      {seed: {}}
    );

    expect(
      getByRole('cell', {name: 'Name'}).querySelector('.typography-infoTableLabel-lg')
    ).toBeInTheDocument();
    expect(
      getByRole('cell', {name: 'Jane'}).querySelector('.typography-infoTableValue-lg')
    ).toBeInTheDocument();
  });
});
