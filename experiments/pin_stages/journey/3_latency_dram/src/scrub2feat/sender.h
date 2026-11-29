#ifndef SENDER_H
#define SENDER_H
/* The SENDER (victim): the cooperating party that MODULATES the secret bit onto
 * this slot's perceptron row. */
void sender_setup(void);             /* warm the dummy line once (Secret-0 = hit)  */
void sender_send(int slot, int bit); /* encode one bit onto this slot's row        */
#endif
