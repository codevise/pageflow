import React, {useCallback, useState} from 'react';

import {useI18n, useLocale} from 'pageflow-scrolled/frontend';
import {Thread} from './Thread';
import {CommentThreadReadsSnapshot} from './commentThreadReadsSnapshot';
import {useActivityEntries} from './activityEntries';
import {useCurrentUser} from './ReviewStateProvider';
import {formatDate} from './formatDate';
import {getLocalStorage} from './localStorage';
import {postUpdateThreadMessage} from './postMessage';

import RemoveIcon from './images/remove.svg';
import styles from './ActivityList.module.css';

const filtersStorageKey = 'pageflow.scrolled.activityFilters';

const filters = [
  {name: 'new', matches: entry => entry.unreadCount > 0},
  {name: 'participating', matches: (entry, {currentUser}) => participatedIn(entry.thread, currentUser)}
];

export function ActivityList({
  onEntryClick, highlightedThreadId, pageSize = 30, children = defaultLayout
}) {
  return (
    <CommentThreadReadsSnapshot>
      <Entries onEntryClick={onEntryClick}
               highlightedThreadId={highlightedThreadId}
               pageSize={pageSize}
               layout={children} />
    </CommentThreadReadsSnapshot>
  );
}

function defaultLayout({list, filter}) {
  return (
    <>
      {filter && <div className={styles.filter}>{filter}</div>}
      {list}
    </>
  );
}

// The entries have to be read inside the snapshot for the freeze to apply.
function Entries({onEntryClick, highlightedThreadId, pageSize, layout}) {
  const {t} = useI18n({locale: 'ui'});
  const allEntries = useActivityEntries();
  const currentUser = useCurrentUser();
  const [storedFilterNames, setStoredFilterNames] = useStoredFilterNames();

  if (!allEntries.length) {
    return layout({
      list: <BlankSlate text={t('pageflow_scrolled.review.activity.no_activity_yet')} />,
      filter: null
    });
  }

  const context = {currentUser};
  const availableFilters = filters.filter(filter =>
    allEntries.some(entry => filter.matches(entry, context))
  );
  const activeFilters = availableFilters.filter(filter =>
    storedFilterNames.includes(filter.name)
  );

  const entries = allEntries.filter(entry =>
    activeFilters.every(filter => filter.matches(entry, context))
  );

  return layout({
    filter: <FilterPills availableFilters={availableFilters}
                         activeFilters={activeFilters}
                         storedFilterNames={storedFilterNames}
                         onChange={setStoredFilterNames} />,
    list: entries.length ?
          <EntryList entries={entries}
                     pageSize={pageSize}
                     highlightedThreadId={highlightedThreadId}
                     onEntryClick={onEntryClick} /> :
          <BlankSlate text={t('pageflow_scrolled.review.activity.no_matching_activity')} />
  });
}

function EntryList({entries, pageSize, highlightedThreadId, onEntryClick}) {
  const {t} = useI18n({locale: 'ui'});
  const [pages, setPages] = useState(1);
  const shown = entries.slice(0, pages * pageSize);

  return (
    <div className={styles.list}>
      {dayGroups(shown).map(group =>
        <React.Fragment key={group.day}>
          <DayHeading day={group.day} at={group.at} />
          {group.entries.map(entry =>
            <Entry key={entry.key}
                   entry={entry}
                   day={group.day}
                   highlighted={entry.threadId === highlightedThreadId}
                   onClick={onEntryClick && (() => onEntryClick(entry))} />
          )}
        </React.Fragment>
      )}

      {shown.length < entries.length &&
        <button className={styles.showMore} onClick={() => setPages(pages + 1)}>
          {t('pageflow_scrolled.review.activity.show_more')}
        </button>}
    </div>
  );
}

function useStoredFilterNames() {
  const [filterNames, setFilterNames] = useState(readFilterNames);

  const store = useCallback(names => {
    setFilterNames(names);

    const storage = getLocalStorage();

    if (storage) {
      storage[filtersStorageKey] = names.join(',');
    }
  }, []);

  return [filterNames, store];
}

function readFilterNames() {
  return (getLocalStorage()?.[filtersStorageKey] || '').split(',').filter(Boolean);
}

function participatedIn(thread, currentUser) {
  return !!currentUser &&
         thread.comments.some(comment => comment.creatorId === currentUser.id);
}

function FilterPills({availableFilters, activeFilters, storedFilterNames, onChange}) {
  const {t} = useI18n({locale: 'ui'});

  function toggle(name) {
    onChange(storedFilterNames.includes(name) ?
             storedFilterNames.filter(storedName => storedName !== name) :
             [...storedFilterNames, name]);
  }

  return (
    <div className={styles.pills}
         role="group"
         aria-label={t('pageflow_scrolled.review.activity.filters.label')}>
      {filters.map(filter => {
        const available = availableFilters.includes(filter);
        const active = activeFilters.includes(filter);

        return (
          <button key={filter.name}
                  type="button"
                  className={styles.pill}
                  disabled={!available}
                  title={available ?
                         undefined :
                         t(`pageflow_scrolled.review.activity.filters.unavailable.${filter.name}`)}
                  aria-pressed={active}
                  onClick={() => toggle(filter.name)}>
            {t(`pageflow_scrolled.review.activity.filters.${filter.name}`)}
            {active && <RemoveIcon className={styles.removeIcon} aria-hidden="true" />}
          </button>
        );
      })}
    </div>
  );
}

function BlankSlate({text}) {
  return <p className={styles.blankSlate}>{text}</p>;
}

function Entry({entry, day, highlighted, onClick}) {
  const {t} = useI18n({locale: 'ui'});
  const [expanded, setExpanded] = useState(false);
  const [collapsed, setCollapsed] = useState(false);

  return (
    <div className={styles.entry}>
      <p className={styles.summary}>{summary(t, entry, day)}</p>
      <Thread thread={entry.thread}
              visibleReplyCount={expanded ? undefined : visibleReplyCount(entry, day)}
              onExpandReplies={() => setExpanded(true)}
              collapsed={collapsed}
              onToggle={() => setCollapsed(!collapsed)}
              showUnreadMarker
              markReadWhenHighlighted
              onClick={onClick}
              highlighted={highlighted}
              onResolve={() => postUpdateThreadMessage({
                threadId: entry.threadId,
                resolved: !entry.resolved
              })} />
    </div>
  );
}

function summary(t, {thread}, day) {
  const replies = thread.comments.slice(1);

  const parts = [
    onDay(thread.comments[0], day) &&
      t('pageflow_scrolled.review.activity.summary.topic'),
    replyCountPart(t, replies.filter(reply => onDay(reply, day)).length),
    thread.resolvedAt && dayOf(thread.resolvedAt) === day &&
      t('pageflow_scrolled.review.activity.summary.resolution')
  ].filter(Boolean);

  return joinParts(t, parts);
}

function replyCountPart(t, count) {
  return count > 0 &&
         t('pageflow_scrolled.review.activity.summary.reply_count', {count});
}

function onDay(comment, day) {
  return dayOf(comment.createdAt) === day;
}

function joinParts(t, parts) {
  if (parts.length < 2) {
    return parts[0];
  }

  return [parts.slice(0, -1).join(', '), parts[parts.length - 1]]
    .join(t('pageflow_scrolled.review.activity.summary.and'));
}

function visibleReplyCount({thread, unreadCommentIds}, day) {
  const replies = thread.comments.slice(1);

  const starts = [
    replies.findIndex(reply => unreadCommentIds.includes(reply.id)),
    replies.findIndex(reply => dayOf(reply.createdAt) === day)
  ].filter(index => index >= 0);

  return starts.length ? replies.length - Math.min(...starts) :
                         Math.min(replies.length, 1);
}

function DayHeading({day, at}) {
  const {t} = useI18n({locale: 'ui'});
  const locale = useLocale({locale: 'ui'});

  return (
    <h3 className={styles.dayHeading}>
      <time dateTime={day}>{dayLabel(t, {day, at}, locale)}</time>
    </h3>
  );
}

function dayGroups(entries) {
  const groups = [];

  entries.forEach(entry => {
    const day = dayOf(entry.at);
    const current = groups[groups.length - 1];

    if (current && current.day === day) {
      current.entries.push(entry);
    }
    else {
      groups.push({day, at: entry.at, entries: [entry]});
    }
  });

  return groups;
}

function dayOf(at) {
  const date = new Date(at);
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');

  return `${date.getFullYear()}-${month}-${day}`;
}

// Formatted from a timestamp within the day: a bare date parses as UTC
// midnight, which reads as the day before west of it.
function dayLabel(t, {day, at}, locale) {
  const days = daysSince(day);

  if (days === 0) {
    return t('pageflow_scrolled.review.activity.today');
  }

  if (days === 1) {
    return t('pageflow_scrolled.review.activity.yesterday');
  }

  return formatDate(at, locale);
}

function daysSince(day) {
  const [year, month, date] = day.split('-').map(Number);
  const then = new Date(year, month - 1, date);
  const now = new Date();

  return Math.round(
    (new Date(now.getFullYear(), now.getMonth(), now.getDate()) - then) / 86400000
  );
}
