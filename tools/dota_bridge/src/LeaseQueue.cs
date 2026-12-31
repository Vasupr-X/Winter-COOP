using System;
using System.Collections.Generic;
using System.Security.Cryptography;
using System.Threading;

namespace WinterCoop.DotaBridge
{
    public sealed class LeaseAcquireResult
    {
        public int HttpStatus;
        public Dictionary<string, object> Payload;
        public bool WasPromoted;
        public string GrantedLeaseId;
    }

    public sealed class LeaseQueue
    {
        private sealed class ActiveLease
        {
            public string LeaseId;
            public string AgentId;
            public string TicketId;
            public string Purpose;
            public DateTime AcquiredUtc;
            public DateTime ExpiresUtc;
            public int DefaultTtlSec;
        }

        private sealed class QueueEntry
        {
            public string TicketId;
            public string AgentId;
            public string Purpose;
            public int TtlSec;
            public DateTime EnqueuedUtc;
            public ManualResetEventSlim Signal;
            public ActiveLease Granted;
            public bool Aborted;
        }

        private const int MAX_QUEUE_LENGTH = 16;
        private const int MAX_ACTIVE_WAITERS = 8;

        private readonly object _lock = new object();
        private readonly List<QueueEntry> _queue = new List<QueueEntry>();
        private ActiveLease _active;
        private bool _aborted;
        private int _activeWaiters;
        private volatile bool _hasActiveLease;
        private volatile string _activeLeaseIdSnapshot = "-";
        private long _activeExpiresUtcTicks;
        private Action<string, string> _onNewLeaseGranted;

        public Action<string, string> OnNewLeaseGranted
        {
            get { return _onNewLeaseGranted; }
            set { _onNewLeaseGranted = value; }
        }

        public bool HasActiveLeaseFast
        {
            get
            {
                if (!_hasActiveLease) return false;
                long expTicks = Interlocked.Read(ref _activeExpiresUtcTicks);
                return expTicks > 0 && DateTime.UtcNow.Ticks < expTicks;
            }
        }

        public string ActiveLeaseIdFast
        {
            get
            {
                if (!HasActiveLeaseFast) return "-";
                string snap = _activeLeaseIdSnapshot;
                return string.IsNullOrEmpty(snap) ? "-" : snap;
            }
        }

        private void UpdateActiveSnapshotLocked()
        {
            if (_active == null)
            {
                _hasActiveLease = false;
                Interlocked.Exchange(ref _activeExpiresUtcTicks, 0);
                _activeLeaseIdSnapshot = "-";
            }
            else
            {
                string id = _active.LeaseId;
                _activeLeaseIdSnapshot = _active.AgentId + ":" + id.Substring(0, Math.Min(8, id.Length));
                Interlocked.Exchange(ref _activeExpiresUtcTicks, _active.ExpiresUtc.Ticks);
                _hasActiveLease = true;
            }
        }

        private static string GenerateLeaseId()
        {
            byte[] buf = new byte[16];
            using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider())
            {
                rng.GetBytes(buf);
            }
            return "wc_" + SecurityManager.ToLowerHex(buf);
        }

        private static string GenerateTicketId()
        {
            byte[] buf = new byte[16];
            using (RNGCryptoServiceProvider rng = new RNGCryptoServiceProvider())
            {
                rng.GetBytes(buf);
            }
            return "tkt_" + SecurityManager.ToLowerHex(buf);
        }

        private static int ClampInt(int value, int min, int max)
        {
            if (value < min) return min;
            if (value > max) return max;
            return value;
        }

        private double RemainingSecLocked(DateTime now)
        {
            if (_active == null) return 0;
            double sec = (_active.ExpiresUtc - now).TotalSeconds;
            return sec > 0 ? Math.Round(sec, 2) : 0;
        }

        private void PruneExpiredLocked(DateTime now, out string promotedLeaseId, out string promotedAgentId)
        {
            promotedLeaseId = null;
            promotedAgentId = null;
            if (_active != null && now >= _active.ExpiresUtc)
            {
                _active = null;
                UpdateActiveSnapshotLocked();
                PromoteNextLocked(now, out promotedLeaseId, out promotedAgentId);
            }
        }

        private void PromoteNextLocked(DateTime now, out string promotedLeaseId, out string promotedAgentId)
        {
            promotedLeaseId = null;
            promotedAgentId = null;
            if (_aborted || _active != null) return;
            while (_queue.Count > 0)
            {
                QueueEntry next = _queue[0];
                _queue.RemoveAt(0);
                if (next.Aborted)
                {
                    continue;
                }
                ActiveLease lease = new ActiveLease();
                lease.LeaseId = GenerateLeaseId();
                lease.AgentId = next.AgentId;
                lease.TicketId = next.TicketId;
                lease.Purpose = next.Purpose;
                lease.DefaultTtlSec = next.TtlSec;
                lease.AcquiredUtc = now;
                lease.ExpiresUtc = now.AddSeconds(next.TtlSec);
                _active = lease;
                UpdateActiveSnapshotLocked();
                next.Granted = lease;
                // Intentionally never Dispose() ManualResetEventSlim (no .WaitHandle accessed => zero kernel handle).
                next.Signal.Set();
                promotedLeaseId = lease.LeaseId;
                promotedAgentId = lease.AgentId;
                break;
            }
        }

        private void NotifyNewLease(string leaseId, string agentId)
        {
            if (string.IsNullOrEmpty(leaseId)) return;
            Action<string, string> cb = _onNewLeaseGranted;
            if (cb != null)
            {
                try { cb(leaseId, agentId ?? ""); } catch { }
            }
        }

        public bool HasActiveLease()
        {
            string pId;
            string pAgent;
            bool active;
            lock (_lock)
            {
                PruneExpiredLocked(DateTime.UtcNow, out pId, out pAgent);
                active = (_active != null);
            }
            NotifyNewLease(pId, pAgent);
            return active;
        }

        public bool MatchesActiveLease(string leaseId)
        {
            if (string.IsNullOrEmpty(leaseId)) return false;
            string pId;
            string pAgent;
            bool matched;
            lock (_lock)
            {
                PruneExpiredLocked(DateTime.UtcNow, out pId, out pAgent);
                matched = (_active != null && SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId));
            }
            NotifyNewLease(pId, pAgent);
            return matched;
        }

        public string GetActiveLeaseIdForLog()
        {
            // Pure lock-free, mutation-free snapshot read (safe from hook thread & audit log)
            return ActiveLeaseIdFast;
        }

        public LeaseAcquireResult Acquire(string agentId, string purpose, int ttlSec, int waitSec)
        {
            return Acquire(agentId, purpose, ttlSec, waitSec, "");
        }

        public LeaseAcquireResult Acquire(string agentId, string purpose, int ttlSec, int waitSec, string ticketId)
        {
            LeaseAcquireResult res = new LeaseAcquireResult();
            if (!SecurityManager.IsValidSafeId(agentId))
            {
                res.HttpStatus = 400;
                res.Payload = new Dictionary<string, object>();
                res.Payload["ok"] = false;
                res.Payload["error"] = "invalid_agent_id";
                return res;
            }
            if (purpose == null) purpose = "";
            if (purpose.Length > 200) purpose = purpose.Substring(0, 200);
            ttlSec = ClampInt(ttlSec <= 0 ? 120 : ttlSec, 10, 600);
            waitSec = ClampInt(waitSec < 0 ? 0 : waitSec, 0, 30);

            QueueEntry entry = null;
            bool shouldWait = false;
            string notifyId1 = null;
            string notifyAgent1 = null;
            string notifyId2 = null;
            string notifyAgent2 = null;
            bool returnedEarly = false;

            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out notifyId1, out notifyAgent1);

                if (_aborted)
                {
                    res.HttpStatus = 503;
                    res.Payload = new Dictionary<string, object>();
                    res.Payload["ok"] = false;
                    res.Payload["error"] = "kill_switch_tripped";
                    returnedEarly = true;
                }
                else if (_active != null && !string.IsNullOrEmpty(ticketId) && !string.IsNullOrEmpty(_active.TicketId) &&
                    SecurityManager.ConstantTimeEqualsString(_active.TicketId, ticketId) &&
                    string.Equals(_active.AgentId, agentId, StringComparison.Ordinal))
                {
                    res.HttpStatus = 200;
                    res.WasPromoted = true;
                    res.GrantedLeaseId = _active.LeaseId;
                    res.Payload = BuildGrantedPayload(_active, now);
                    returnedEarly = true;
                }
                else if (_active == null && _queue.Count == 0)
                {
                    ActiveLease lease = new ActiveLease();
                    lease.LeaseId = GenerateLeaseId();
                    lease.AgentId = agentId;
                    lease.TicketId = "";
                    lease.Purpose = purpose;
                    lease.DefaultTtlSec = ttlSec;
                    lease.AcquiredUtc = now;
                    lease.ExpiresUtc = now.AddSeconds(ttlSec);
                    _active = lease;
                    UpdateActiveSnapshotLocked();

                    res.HttpStatus = 200;
                    res.GrantedLeaseId = lease.LeaseId;
                    res.Payload = BuildGrantedPayload(lease, now);
                    notifyId2 = lease.LeaseId;
                    notifyAgent2 = lease.AgentId;
                    returnedEarly = true;
                }
                else
                {
                    // Match existing waiter by secret ticket_id first
                    int existingIdx = -1;
                    if (!string.IsNullOrEmpty(ticketId))
                    {
                        for (int i = 0; i < _queue.Count; i++)
                        {
                            if (SecurityManager.ConstantTimeEqualsString(_queue[i].TicketId, ticketId) &&
                                string.Equals(_queue[i].AgentId, agentId, StringComparison.Ordinal))
                            {
                                existingIdx = i;
                                entry = _queue[i];
                                break;
                            }
                        }
                    }
                    // Deduplicate same agent_id in queue without leaking existing ticket_id
                    if (entry == null)
                    {
                        for (int i = 0; i < _queue.Count; i++)
                        {
                            if (string.Equals(_queue[i].AgentId, agentId, StringComparison.Ordinal))
                            {
                                res.HttpStatus = 409;
                                res.Payload = BuildConflictPayloadLocked("agent_already_queued", now);
                                res.Payload["position"] = i + 1;
                                returnedEarly = true;
                                break;
                            }
                        }
                    }
                    if (!returnedEarly && entry == null)
                    {
                        if (_queue.Count >= MAX_QUEUE_LENGTH)
                        {
                            res.HttpStatus = 503;
                            res.Payload = BuildConflictPayloadLocked("lease_queue_full", now);
                            returnedEarly = true;
                        }
                        else
                        {
                            entry = new QueueEntry();
                            entry.TicketId = GenerateTicketId();
                            entry.AgentId = agentId;
                            entry.Purpose = purpose;
                            entry.TtlSec = ttlSec;
                            entry.EnqueuedUtc = now;
                            entry.Signal = new ManualResetEventSlim(false);
                            _queue.Add(entry);
                            existingIdx = _queue.Count - 1;
                        }
                    }

                    if (!returnedEarly)
                    {
                        if (waitSec > 0 && _activeWaiters < MAX_ACTIVE_WAITERS)
                        {
                            _activeWaiters++;
                            shouldWait = true;
                        }
                        else
                        {
                            res.HttpStatus = 202;
                            res.Payload = BuildQueuedPayloadLocked(entry, existingIdx + 1, now);
                            if (waitSec > 0)
                            {
                                res.Payload["wait_throttled"] = true;
                            }
                            returnedEarly = true;
                        }
                    }
                }
            }

            // ALWAYS invoke external callbacks OUTSIDE _lock!
            NotifyNewLease(notifyId1, notifyAgent1);
            NotifyNewLease(notifyId2, notifyAgent2);

            if (returnedEarly)
            {
                return res;
            }

            if (shouldWait)
            {
                try
                {
                    entry.Signal.Wait(waitSec * 1000);
                }
                finally
                {
                    lock (_lock) { _activeWaiters--; }
                }
            }

            string notifyId3 = null;
            string notifyAgent3 = null;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out notifyId3, out notifyAgent3);
                if (entry.Aborted || _aborted)
                {
                    res.HttpStatus = 503;
                    res.Payload = new Dictionary<string, object>();
                    res.Payload["ok"] = false;
                    res.Payload["error"] = "kill_switch_tripped";
                }
                else if (entry.Granted != null)
                {
                    ActiveLease g = entry.Granted;
                    if (ReferenceEquals(_active, g) && now < g.ExpiresUtc)
                    {
                        res.HttpStatus = 200;
                        res.WasPromoted = true;
                        res.GrantedLeaseId = g.LeaseId;
                        res.Payload = BuildGrantedPayload(g, now);
                    }
                    else
                    {
                        res.HttpStatus = 409;
                        res.Payload = BuildConflictPayloadLocked("lease_expired_during_wait", now);
                    }
                }
                else
                {
                    int pos = _queue.IndexOf(entry) + 1;
                    res.HttpStatus = 202;
                    res.Payload = BuildQueuedPayloadLocked(entry, pos, now);
                }
            }
            NotifyNewLease(notifyId3, notifyAgent3);
            return res;
        }

        public LeaseAcquireResult Heartbeat(string leaseId, int? extendSec)
        {
            LeaseAcquireResult res = new LeaseAcquireResult();
            res.Payload = new Dictionary<string, object>();
            string pId;
            string pAgent;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out pId, out pAgent);
                if (_active == null || string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    res.HttpStatus = 409;
                    res.Payload = BuildConflictPayloadLocked("lease_mismatch_or_expired", now);
                }
                else
                {
                    int ttl = extendSec.HasValue ? ClampInt(extendSec.Value, 10, 600) : _active.DefaultTtlSec;
                    _active.ExpiresUtc = now.AddSeconds(ttl);
                    UpdateActiveSnapshotLocked();
                    res.HttpStatus = 200;
                    res.Payload["ok"] = true;
                    res.Payload["state"] = "active";
                    res.Payload["agent_id"] = _active.AgentId;
                    res.Payload["expires_in_sec"] = RemainingSecLocked(now);
                    res.Payload["expires_utc"] = _active.ExpiresUtc.ToString("o");
                }
            }
            NotifyNewLease(pId, pAgent);
            return res;
        }

        public LeaseAcquireResult Release(string leaseId)
        {
            LeaseAcquireResult res = new LeaseAcquireResult();
            res.Payload = new Dictionary<string, object>();
            string pId1;
            string pAgent1;
            string pId2 = null;
            string pAgent2 = null;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out pId1, out pAgent1);
                if (_active == null || string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    res.HttpStatus = 409;
                    res.Payload = BuildConflictPayloadLocked("lease_mismatch_or_not_active", now);
                }
                else
                {
                    string releasedAgent = _active.AgentId;
                    _active = null;
                    UpdateActiveSnapshotLocked();
                    PromoteNextLocked(now, out pId2, out pAgent2);
                    res.HttpStatus = 200;
                    res.Payload["ok"] = true;
                    res.Payload["state"] = "released";
                    res.Payload["released_agent_id"] = releasedAgent;
                    if (_active != null)
                    {
                        res.Payload["promoted_agent_id"] = _active.AgentId;
                        res.Payload["promoted_expires_in_sec"] = RemainingSecLocked(now);
                    }
                    else
                    {
                        res.Payload["promoted_agent_id"] = null;
                    }
                }
            }
            NotifyNewLease(pId1, pAgent1);
            NotifyNewLease(pId2, pAgent2);
            return res;
        }

        public bool ValidateActiveLease(string leaseId, out Dictionary<string, object> conflictPayload)
        {
            conflictPayload = null;
            string pId;
            string pAgent;
            bool valid;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out pId, out pAgent);
                if (_active == null)
                {
                    conflictPayload = BuildConflictPayloadLocked("no_active_lease", now);
                    valid = false;
                }
                else if (string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    conflictPayload = BuildConflictPayloadLocked("lease_held_by_another_agent", now);
                    valid = false;
                }
                else
                {
                    valid = true;
                }
            }
            NotifyNewLease(pId, pAgent);
            return valid;
        }

        public Dictionary<string, object> GetStatus()
        {
            string pId;
            string pAgent;
            Dictionary<string, object> status;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now, out pId, out pAgent);
                status = new Dictionary<string, object>();
                status["ok"] = true;
                status["busy"] = (_active != null);
                if (_active != null)
                {
                    Dictionary<string, object> holder = new Dictionary<string, object>();
                    holder["agent_id"] = _active.AgentId;
                    holder["purpose"] = _active.Purpose;
                    holder["lease_prefix"] = _active.LeaseId.Substring(0, Math.Min(10, _active.LeaseId.Length));
                    holder["acquired_utc"] = _active.AcquiredUtc.ToString("o");
                    holder["expires_utc"] = _active.ExpiresUtc.ToString("o");
                    holder["expires_in_sec"] = RemainingSecLocked(now);
                    status["holder"] = holder;
                }
                else
                {
                    status["holder"] = null;
                }

                List<object> q = new List<object>();
                for (int i = 0; i < _queue.Count; i++)
                {
                    Dictionary<string, object> item = new Dictionary<string, object>();
                    item["position"] = i + 1;
                    item["agent_id"] = _queue[i].AgentId;
                    item["purpose"] = _queue[i].Purpose;
                    item["ttl_sec"] = _queue[i].TtlSec;
                    item["waited_sec"] = Math.Round((now - _queue[i].EnqueuedUtc).TotalSeconds, 2);
                    q.Add(item);
                }
                status["queue_length"] = _queue.Count;
                status["queue"] = q;
            }
            NotifyNewLease(pId, pAgent);
            return status;
        }

        public void AbortAllOnKill()
        {
            lock (_lock)
            {
                _aborted = true;
                _active = null;
                UpdateActiveSnapshotLocked();
                for (int i = 0; i < _queue.Count; i++)
                {
                    _queue[i].Aborted = true;
                    _queue[i].Signal.Set();
                }
                _queue.Clear();
            }
        }

        private Dictionary<string, object> BuildGrantedPayload(ActiveLease lease, DateTime now)
        {
            Dictionary<string, object> p = new Dictionary<string, object>();
            p["ok"] = true;
            p["state"] = "granted";
            p["lease_id"] = lease.LeaseId;
            p["agent_id"] = lease.AgentId;
            p["purpose"] = lease.Purpose;
            p["expires_utc"] = lease.ExpiresUtc.ToString("o");
            p["expires_in_sec"] = RemainingSecLocked(now);
            p["queue_length"] = _queue.Count;
            return p;
        }

        private Dictionary<string, object> BuildQueuedPayloadLocked(QueueEntry entry, int position, DateTime now)
        {
            Dictionary<string, object> p = new Dictionary<string, object>();
            p["ok"] = true;
            p["state"] = "queued";
            p["ticket_id"] = entry.TicketId;
            p["position"] = position;
            p["holder"] = _active != null ? _active.AgentId : null;
            p["holder_purpose"] = _active != null ? _active.Purpose : null;
            p["holder_expires_in_sec"] = RemainingSecLocked(now);
            p["queue_length"] = _queue.Count;
            return p;
        }

        private Dictionary<string, object> BuildConflictPayloadLocked(string code, DateTime now)
        {
            Dictionary<string, object> p = new Dictionary<string, object>();
            p["ok"] = false;
            p["error"] = code;
            p["holder"] = _active != null ? _active.AgentId : null;
            p["holder_purpose"] = _active != null ? _active.Purpose : null;
            p["holder_expires_in_sec"] = RemainingSecLocked(now);
            p["queue_length"] = _queue.Count;
            return p;
        }
    }
}
