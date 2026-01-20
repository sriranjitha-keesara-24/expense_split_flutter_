const express = require('express');
const cors = require('cors');
const dotenv = require('dotenv');
const connectDB = require('./config/db');

// Load environment variables
dotenv.config();

// Connect to database
connectDB();

const app = express();

// Middleware
app.use(cors({
    origin: '*', // For development
    credentials: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'PATCH']
}));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));

// Static folder for uploads
app.use('/uploads', express.static('uploads'));

// Routes
app.use('/api/auth', require('./routes/authRoutes'));
app.use('/api/users', require('./routes/userRoutes'));
app.use('/api/groups', require('./routes/groupRoutes'));
app.use('/api/expenses', require('./routes/expenseRoutes'));
app.use('/api/settlements', require('./routes/settlementRoutes'));
app.use('/api/analytics', require('./routes/analyticsRoutes'));
app.use('/api/notifications', require('./routes/notificationRoutes'));
app.use('/api/chat', require('./routes/chatRoutes'));


// Health check route
app.get('/api/health', (req, res) => {
    res.json({ status: 'OK', message: 'Server is running' });
});

// Error handling middleware
app.use(require('./middleware/errorHandler'));

// Socket.io Setup
const http = require('http');
const socketIo = require('socket.io');
const Message = require('./models/Message');

const server = http.createServer(app);
const io = socketIo(server, {
    cors: {
        origin: "*", // Allow all origins for socket.io in dev
        methods: ["GET", "POST"],
        credentials: true,
        transports: ['websocket', 'polling']
    }
});

io.on('connection', (socket) => {
    console.log('New client connected');

    socket.on('join_group', (groupId) => {
        socket.join(groupId);
        console.log(`Client joined group: ${groupId}`);
    });

    socket.on('send_message', async (data) => {
        try {
            const { groupId, userId, content, type = 'text', relatedId, onModel } = data;

            // Save message to database
            const message = await Message.create({
                group: groupId,
                sender: userId,
                content,
                type,
                relatedId,
                onModel
            });

            // Populate sender details for real-time update
            await message.populate('sender', 'name email');
            if (relatedId) await message.populate('relatedId');

            // Emit to room
            io.to(groupId).emit('receive_message', message);
        } catch (error) {
            console.error('Error sending message:', error);
        }
    });

    socket.on('delete_message', async (data) => {
        try {
            const { messageId, groupId, userId } = data;

            const message = await Message.findById(messageId);

            if (!message) return;

            // Check if user is sender
            if (message.sender.toString() !== userId) {
                return;
            }

            await Message.findByIdAndDelete(messageId);

            // Emit to room
            io.to(groupId).emit('message_deleted', messageId);
        } catch (error) {
            console.error('Error deleting message:', error);
        }
    });

    socket.on('disconnect', () => {
        console.log('Client disconnected');
    });
});

const PORT = process.env.PORT || 5000;
const HOST = '0.0.0.0'; // Listen on all network interfaces

server.listen(PORT, HOST, () => {
    console.log(`Server running in ${process.env.NODE_ENV} mode on http://${HOST}:${PORT}`);
});
