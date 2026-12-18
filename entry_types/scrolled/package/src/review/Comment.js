import React, {useCallback, useState} from 'react';

import {useI18n, useLocale} from 'pageflow-scrolled/frontend';
import {Avatar} from './Avatar';
import {CommentMenu} from './CommentMenu';
import {useCurrentUser, useUpdateComment} from './ReviewStateProvider';
import {autoGrow, autoResize} from './autoGrow';
import {formatDate, formatDateTime} from './formatDate';
import {isSubmitShortcut} from './submitShortcut';
import {AutoLinkText} from './AutoLinkText';

import EditIcon from './images/edit.svg';
import styles from './Comment.module.css';

export function Comment({
  comment, threadId, showQuote, editing, onEdit, onEditEnd, menuItems = [], menuLabel
}) {
  const {t} = useI18n({locale: 'ui'});
  const locale = useLocale({locale: 'ui'});
  const currentUser = useCurrentUser();

  const editable = !!onEdit && comment.creatorId === currentUser?.id;

  const items = [
    ...(editable ?
        [{icon: EditIcon, label: t('pageflow_scrolled.review.edit_comment'), onSelect: onEdit}] :
        []),
    ...menuItems
  ];

  return (
    <div>
      <div className={styles.header}>
        <Avatar name={comment.creatorName} />
        <div className={styles.headerText}>
          <span className={styles.author}>
            {comment.creatorName || t('pageflow_scrolled.review.deleted_user')}
          </span>
          {comment.createdAt &&
            <time className={styles.timestamp} dateTime={comment.createdAt}>
              {formatDate(comment.createdAt, locale)}
            </time>}
        </div>
        {items.length > 0 &&
          <span className={styles.headerMenu}>
            <CommentMenu label={menuLabel || t('pageflow_scrolled.review.comment_actions')}
                         items={items} />
          </span>}
      </div>
      {showQuote &&
        <blockquote className={styles.quote}>{comment.quote}</blockquote>}
      {editing
        ? <EditForm comment={comment} threadId={threadId} onDone={onEditEnd} />
        : <>
            <p className={styles.body}><AutoLinkText text={comment.body} /></p>
            {comment.editedAt &&
              <p className={styles.editedHint}>
                {t('pageflow_scrolled.review.edited',
                   {date: formatDateTime(comment.editedAt, locale)})}
              </p>}
          </>}
    </div>
  );
}

function EditForm({comment, threadId, onDone}) {
  const {t} = useI18n({locale: 'ui'});

  const [body, setBody] = useState(comment.body);
  const hasText = body.trim().length > 0;

  const updateComment = useUpdateComment({threadId, commentId: comment.id});

  // Focusing without preventScroll yanks the page to the top before
  // floating-ui has positioned the portaled popover.
  const setInputRef = useCallback(node => {
    autoResize(node);
    node?.focus({preventScroll: true});
  }, []);

  function handleChange(e) {
    setBody(e.target.value);
    autoGrow(e.target);
  }

  function handleSubmit(event) {
    event.preventDefault();
    save();
  }

  function handleKeyDown(event) {
    if (isSubmitShortcut(event)) {
      event.preventDefault();
      save();
    }
  }

  function save() {
    if (!hasText) return;

    updateComment(body);
    onDone();
  }

  return (
    <form className={styles.editForm} onSubmit={handleSubmit}>
      <textarea className={styles.editInput}
                ref={setInputRef}
                value={body}
                onChange={handleChange}
                onKeyDown={handleKeyDown}
                rows={1} />
      <div className={styles.editActions}>
        <button className={styles.cancelButton} type="button" onClick={onDone}>
          {t('pageflow_scrolled.review.cancel')}
        </button>
        <button className={styles.saveButton} type="submit" disabled={!hasText}>
          {t('pageflow_scrolled.review.save')}
        </button>
      </div>
    </form>
  );
}
