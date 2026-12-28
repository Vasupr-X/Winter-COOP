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

        private readonly object _lock = new object();
        private readonly List<QueueEntry> _queue = new List<QueueEntry>();
        private ActiveLease _active;
        private bool _aborted;
        private Action<string, string> _onNewLeaseGranted;

        public Action<string, string> OnNewLeaseGranted
        {
            get { return _onNewLeaseGranted; }
            set { _onNewLeaseGranted = value; }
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

        private void PruneExpiredLocked(DateTime now)
        {
            if (_active != null && now >= _active.ExpiresUtc)
            {
                _active = null;
                PromoteNextLocked(now);
            }
        }

        private void PromoteNextLocked(DateTime now)
        {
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
                next.Granted = lease;
                next.Signal.Set();
                NotifyNewLease(lease.LeaseId, lease.AgentId);
                break;
            }
        }

        private void NotifyNewLease(string leaseId, string agentId)
        {
            Action<string, string> cb = _onNewLeaseGranted;
            if (cb != null)
            {
                try { cb(leaseId, agentId); } catch { }
            }
        }

        public bool HasActiveLease()
        {
            lock (_lock)
            {
                PruneExpiredLocked(DateTime.UtcNow);
                return _active != null;
            }
        }

        public string GetActiveLeaseIdForLog()
        {
            lock (_lock)
            {
                PruneExpiredLocked(DateTime.UtcNow);
                if (_active == null) return "-";
                return _active.AgentId + ":" + _active.LeaseId.Substring(0, Math.Min(8, _active.LeaseId.Length));
            }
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

            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);

                if (_aborted)
                {
                    res.HttpStatus = 503;
                    res.Payload = new Dictionary<string, object>();
                    res.Payload["ok"] = false;
                    res.Payload["error"] = "kill_switch_tripped";
                    return res;
                }

                if (_active != null && !string.IsNullOrEmpty(ticketId) && !string.IsNullOrEmpty(_active.TicketId) &&
                    SecurityManager.ConstantTimeEqualsString(_active.TicketId, ticketId) &&
                    string.Equals(_active.AgentId, agentId, StringComparison.Ordinal))
                {
                    res.HttpStatus = 200;
                    res.WasPromoted = true;
                    res.GrantedLeaseId = _active.LeaseId;
                    res.Payload = BuildGrantedPayload(_active, now);
                    return res;
                }

                if (_active == null && _queue.Count == 0)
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

                    res.HttpStatus = 200;
                    res.GrantedLeaseId = lease.LeaseId;
                    res.Payload = BuildGrantedPayload(lease, now);
                    NotifyNewLease(lease.LeaseId, lease.AgentId);
                    return res;
                }

                // Match existing waiter by secret ticket_id first, then agent_id deduplication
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
                if (entry == null)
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

                if (waitSec > 0)
                {
                    shouldWait = true;
                }
                else
                {
                    res.HttpStatus = 202;
                    res.Payload = BuildQueuedPayloadLocked(entry, existingIdx + 1, now);
                    return res;
                }
            }

            if (shouldWait)
            {
                entry.Signal.Wait(waitSec * 1000);
            }

            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);
                if (entry.Aborted || _aborted)
                {
                    res.HttpStatus = 503;
                    res.Payload = new Dictionary<string, object>();
                    res.Payload["ok"] = false;
                    res.Payload["error"] = "kill_switch_tripped";
                    return res;
                }
                if (entry.Granted != null)
                {
                    ActiveLease g = entry.Granted;
                    res.HttpStatus = 200;
                    res.WasPromoted = true;
                    res.GrantedLeaseId = g.LeaseId;
                    res.Payload = BuildGrantedPayload(g, now);
                    return res;
                }
                int pos = _queue.IndexOf(entry) + 1;
                res.HttpStatus = 202;
                res.Payload = BuildQueuedPayloadLocked(entry, pos, now);
                return res;
            }
        }

        public LeaseAcquireResult Heartbeat(string leaseId, int? extendSec)
        {
            LeaseAcquireResult res = new LeaseAcquireResult();
            res.Payload = new Dictionary<string, object>();
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);
                if (_active == null || string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    res.HttpStatus = 409;
                    res.Payload = BuildConflictPayloadLocked("lease_mismatch_or_expired", now);
                    return res;
                }
                int ttl = extendSec.HasValue ? ClampInt(extendSec.Value, 10, 600) : _active.DefaultTtlSec;
                _active.ExpiresUtc = now.AddSeconds(ttl);
                res.HttpStatus = 200;
                res.Payload["ok"] = true;
                res.Payload["state"] = "active";
                res.Payload["agent_id"] = _active.AgentId;
                res.Payload["expires_in_sec"] = RemainingSecLocked(now);
                res.Payload["expires_utc"] = _active.ExpiresUtc.ToString("o");
                return res;
            }
        }

        public LeaseAcquireResult Release(string leaseId)
        {
            LeaseAcquireResult res = new LeaseAcquireResult();
            res.Payload = new Dictionary<string, object>();
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);
                if (_active == null || string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    res.HttpStatus = 409;
                    res.Payload = BuildConflictPayloadLocked("lease_mismatch_or_not_active", now);
                    return res;
                }
                string releasedAgent = _active.AgentId;
                _active = null;
                PromoteNextLocked(now);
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
                return res;
            }
        }

        public bool ValidateActiveLease(string leaseId, out Dictionary<string, object> conflictPayload)
        {
            conflictPayload = null;
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);
                if (_active == null)
                {
                    conflictPayload = BuildConflictPayloadLocked("no_active_lease", now);
                    return false;
                }
                if (string.IsNullOrEmpty(leaseId) || !SecurityManager.ConstantTimeEqualsString(_active.LeaseId, leaseId))
                {
                    conflictPayload = BuildConflictPayloadLocked("lease_held_by_another_agent", now);
                    return false;
                }
                return true;
            }
        }

        public Dictionary<string, object> GetStatus()
        {
            lock (_lock)
            {
                DateTime now = DateTime.UtcNow;
                PruneExpiredLocked(now);
                Dictionary<string, object> status = new Dictionary<string, object>();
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
                return status;
            }
        }

        public void AbortAllOnKill()
        {
            lock (_lock)
            {
                _aborted = true;
                _active = null;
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
