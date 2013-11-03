
## Timestamped, the trilogy

We herewith begin a saga about monitoring with this series entitled <i>"Timestamped: a trilogy in a few parts,"</i> this being the first part, where we introduce a map to count key things, and ensure we can sort it by its integer values.

We will be analysing logs in this unwinding series. Ultimately we gonna hook up a remote Log4j appender to digest our logs to gather stats, and make some judgement calls as to the rapidly changing status of our app.  

### Counter Map

<img align=left src="http://upload.wikimedia.org/wikipedia/commons/thumb/9/9b/Gnome-appointment-soon.svg/200px-Gnome-appointment-soon.svg.png"/>

We herewith begin a saga about monitoring with this series entitled "Timestamped: a trilogy in a few parts," this being the first part, where we introduce a map to count key things, and ensure we can order it by its integer values.

<p>We will be analysing logs in this unwinding series. Ultimately we gonna hook up a remote Log4j appender to digest our logs in order to gather stats, and make some judgement calls as to the rapidly changing status of our app.  

<p>As you can imagine we will need to count so many key things like the number of successes and failures of one thing or another. For this purpose, we introduce the following so-called "counter map."

```java
public class IntegerCounterMap<K> extends TreeMap<K, Integer> {
    private int totalCount = 0;

    public int getInt(K key, int defaultValue) {
        if (!containsKey(key)) {
            return defaultValue;
        } else {
            return get(key);
        }
    }

    public int getInt(K key) {
        return getInt(key, 0);
    }
    
    public void add(K key, int augend) {
        totalCount += augend;
        put(key, new Integer(getInt(key) + augend));
    }
    
    public void increment(K key) {
        add(key, 1);
    }

    public int getTotalCount() {
        return totalCount;
    }

    public int calculateTotalCount() {
        int total = 0;
        for (K key : keySet()) {
            total += getInt(key);
        }
        return total;
    }
    
    public LinkedList<K> descendingValueKeys() {
        return Maps.descendingValueKeys(this);
    }
}
```

<p>where since we are often counting things one by one e.g. as we digest log messages, we provide that <tt>increment()</tt> convenience method.

Our typical key type is <tt>String</tt> e.g. the name of something we are counting e.g. <tt>"ERROR"</tt>. 

```java
    @Test
    public void testCounterMap() {
        IntegerCounterMap<String> counterMap = new IntegerCounterMap();
        counterMap.increment("INFO");
        counterMap.increment("ERROR");
        counterMap.increment("ERROR");
        Assert.assertEquals(100*counterMap.getInt("ERROR")/counterMap.getTotalCount(), 66);
        Assert.assertEquals(counterMap.getInt("WARN"), 0);
        Assert.assertEquals(counterMap.getInt("INFO"), 1);
        Assert.assertEquals(counterMap.getInt("ERROR"), 2);
        Assert.assertEquals(counterMap.size(), 2);
        Assert.assertEquals(counterMap.getTotalCount(), 3);
        Assert.assertEquals(counterMap.getTotalCount(), counterMap.calculateTotalCount());
   }
```

<p>where <tt>getTotalCount()</tt> is used to get a percentage of the total e.g. a 66% error rate, <i>D'oh!</i> 

<p>Note that since WARN is not incremented like the others, it's not put into the map, and so the <tt>size</tt> of map is only the two keys, namely INFO and ERROR.

<p>We have a <tt>descendingValueKeys()</tt> method for when we wanna display counters in descending order, to see the biggest numbers and/or worst culprits. This delegates to the following util class. 

```java
public class Maps {  

    public static <K, V extends Comparable> LinkedList<K> descendingValueKeys(Map<K, V> map) {
        return keyLinkedList(descendingValueEntrySet(map));
    }
    
    public static <K, V extends Comparable> NavigableSet<Entry<K, V>> 
            descendingValueEntrySet(Map<K, V> map) {
        TreeSet set = new TreeSet(new Comparator<Entry<K, V>>() {

            @Override
            public int compare(Entry<K, V> o1, Entry<K, V> o2) {
                return o2.getValue().compareTo(o1.getValue());
            }
        });
        set.addAll(map.entrySet());
        return set;
    }

    public static <K, V> LinkedList<K> keyLinkedList(NavigableSet<Entry<K, V>> entrySet) {
        LinkedList<K> keyList = new LinkedList();
        for (Map.Entry<K, V> entry : entrySet) {
            keyList.add(entry.getKey());
        }
        return keyList;
    }

    public static <K, V extends Comparable> V getMinimumValue(Map<K, V> map) {
        return getMinimumValueEntry(map).getValue();
    }
    ...
}
```

<p>where courtesy of a <tt>TreeMap</tt>, we sort the map's entries by value, and put the thus ordered keys into a <tt>LinkedList</tt> to iterate over e.g. in a <tt>for</tt> each loop.

<p>See also <a href="http://stackoverflow.com/questions/109383/how-to-sort-a-mapkey-value-on-the-values-in-java">stackoverflow.com</a> which helped me with that. 

<p>Let's test this ordering. 

```java
    @Test
    public void testDescendingMap() {
        IntegerCounterMap<String> counterMap = new IntegerCounterMap();
        counterMap.add("BWARN", 0);
        counterMap.add("DEBUG", 1000000);
        counterMap.add("ERROR", 5000);
        counterMap.add("INFO", 1);
        Assert.assertEquals(counterMap.size(), 4);
        Assert.assertEquals(counterMap.descendingValueKeys().getFirst(), "DEBUG");
        Assert.assertEquals(counterMap.descendingValueKeys().getLast(), "BWARN");
        Assert.assertEquals(Maps.getMinimumValue(counterMap).intValue(), 0);
        Assert.assertEquals(Maps.getMaximumValue(counterMap).intValue(), 1000000);
        for (String key : Maps.descendingValueKeys(counterMap)) {
            System.out.printf("%d %s\n", counterMap.get(key), key);
        }
     }
```
<p>where we use BWARN instead of WARN to be sure we aren't picking up the natural ordering. (Yes, that was hiding a bug that bit me in the bum!)

<p>After some DEBUG'ing (with the help of a lot logging), we eventually get what we would have expected...

```java
1000000 DEBUG
1001 ERROR
1 INFO
0 BWARN
```

<p>As so often seems to be the case, we have a million DEBUG messages, a thousand and one ERRORs, with very little INFO to go on, and no bloody warning! <i>"Put that in your internet, put that in your twitter right there."</i>

<h2>Resources</h2>

https://github.com/evanx/vellum - where i will collate these articles and their code.

<h2>Coming soon</h2>

<p>In the next installment, we'll properly introduce the namesake of this series, a so-called <tt>Timestamped</tt> interface, for our "time series" or what-have-you.

```java
public interface Timestamped {
    public long getTimestampMillis();    
}
```

