--!strict
-- Layer 2 (Core): a queue that always hands back the item with the lowest score first. A
-- binary heap, so searching a whole dungeon stays quick.

export type Queue<T> = { items: { T }, scores: { number } }

local MinQueue = {}

function MinQueue.new<T>(): Queue<T>
	return { items = {}, scores = {} }
end

local function swap<T>(queue: Queue<T>, a: number, b: number)
	queue.items[a], queue.items[b] = queue.items[b], queue.items[a]
	queue.scores[a], queue.scores[b] = queue.scores[b], queue.scores[a]
end

function MinQueue.push<T>(queue: Queue<T>, item: T, score: number)
	table.insert(queue.items, item)
	table.insert(queue.scores, score)
	local index = #queue.items
	-- Move up while it beats its parent.
	while index > 1 do
		local parent = math.floor(index / 2)
		if queue.scores[parent] <= queue.scores[index] then
			break
		end
		swap(queue, parent, index)
		index = parent
	end
end

-- Returns nil when the queue is empty.
function MinQueue.pop<T>(queue: Queue<T>): T?
	local count = #queue.items
	if count == 0 then
		return nil
	end
	swap(queue, 1, count)
	local best = table.remove(queue.items)
	table.remove(queue.scores)
	count -= 1
	local index = 1
	-- Move the replacement down below any better child.
	while true do
		local left, right, least = index * 2, index * 2 + 1, index
		if left <= count and queue.scores[left] < queue.scores[least] then
			least = left
		end
		if right <= count and queue.scores[right] < queue.scores[least] then
			least = right
		end
		if least == index then
			return best
		end
		swap(queue, index, least)
		index = least
	end
end

return MinQueue
