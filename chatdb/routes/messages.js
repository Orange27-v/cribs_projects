const express = require('express');
const router = express.Router();
const Message = require('../models/Message');

// Get messages for a conversation (supports optional cursor pagination via ?paginated=1&limit=30&before=<ISO>)
router.get('/:conversationId', async (req, res) => {
    try {
        const { conversationId } = req.params;
        const { paginated, limit, before } = req.query;

        if (paginated === '1' || paginated === 'true') {
            const pageSize = Math.min(Math.max(parseInt(limit, 10) || 30, 1), 100);
            const query = { conversationId };
            if (before) {
                const beforeDate = new Date(before);
                if (!Number.isNaN(beforeDate.getTime())) {
                    query.timestamp = { $lt: beforeDate };
                }
            }

            const docs = await Message.find(query)
                .sort({ timestamp: -1 })
                .limit(pageSize + 1);

            const hasMore = docs.length > pageSize;
            const sliced = hasMore ? docs.slice(0, pageSize) : docs;
            const chronological = sliced.reverse();
            const nextCursor = chronological.length > 0 ? chronological[0].timestamp : null;

            return res.json({
                messages: chronological,
                hasMore,
                nextCursor,
            });
        }

        const messages = await Message.find({ conversationId })
            .sort({ timestamp: 1 }); // Oldest first for chat history

        res.json(messages);
    } catch (error) {
        console.error('Error fetching messages:', error);
        res.status(500).json({ error: 'Server error' });
    }
});

// Delete batch messages
router.delete('/batch', async (req, res) => {
    try {
        const { messageIds } = req.body;

        if (!Array.isArray(messageIds) || messageIds.length === 0) {
            return res.status(400).json({ error: 'Invalid message IDs' });
        }

        await Message.deleteMany({ _id: { $in: messageIds } });

        res.json({ success: true });
    } catch (error) {
        console.error('Error deleting messages:', error);
        res.status(500).json({ error: 'Server error' });
    }
});

module.exports = router;
